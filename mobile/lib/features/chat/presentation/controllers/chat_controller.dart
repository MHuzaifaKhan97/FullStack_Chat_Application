import 'dart:async';
import 'package:get/get.dart';
import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/chat_entity.dart';
import '../../domain/usecases/get_chats_usecase.dart';
import '../../domain/repositories/chat_repository.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/storage/secure_storage.dart';
import '../../../../core/services/socket_service.dart';
import '../../../auth/domain/entities/user_entity.dart';

class ChatController extends GetxController {
  final GetChatsUseCase _getChats;
  final GetMessagesUseCase _getMessages;
  final SendMessageUseCase _sendMessage;
  final ChatRepository _chatRepo;

  ChatController({
    required GetChatsUseCase getChats,
    required GetMessagesUseCase getMessages,
    required SendMessageUseCase sendMessage,
    required ChatRepository chatRepo,
  }) : _getChats = getChats,
       _getMessages = getMessages,
       _sendMessage = sendMessage,
       _chatRepo = chatRepo;

  // ─── Chat list ─────────────────────────────────────────────────────────────
  final chats = <ChatEntity>[].obs;
  final isLoadingChats = false.obs;

  // ─── Current chat ──────────────────────────────────────────────────────────
  final currentChat = Rxn<ChatEntity>();
  final messages = <MessageEntity>[].obs;
  final isLoadingMessages = false.obs;
  final isTyping = false.obs;
  // Fired when a message is received from the OTHER person (not optimistic send).
  // ChatPage listens to this to auto-scroll.
  final incomingMessageSignal = 0.obs;
  String? _currentChatId;
  // Exposed so NotificationService can suppress in-chat foreground notifications.
  String? get currentChatId => _currentChatId;
  String? _currentUserId;
  String? _oldestMessageId;
  bool _hasMore = true;
  Timer? _typingTimer;
  Timer? _heartbeatTimer;

  @override
  void onInit() {
    super.onInit();
    _startHeartbeat();
    _chatRepo.listenToPresence(_onPresenceUpdate);
    // Single global handler covers both in-chat messages and chat-list updates.
    _chatRepo.listenToGlobalMessages(_onGlobalMessage);
  }

  @override
  void onReady() {
    super.onReady();
    // onReady fires after the first frame — all Obx listeners are
    // registered at this point, so assignAll() will never be missed.
    loadChats();
  }

  void _startHeartbeat() {
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      final socket = Get.find<SocketService>();
      if (socket.isConnected.value) {
        socket.emit('heartbeat', {});
      }
    });
  }

  Future<void> loadChats() async {
    isLoadingChats.value = true;
    try {
      final result = await _getChats();
      // Sort newest-first so the most recent conversation is always at top.
      result.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      chats.assignAll(result);
    } catch (e) {
      final msg = _extractError(e);
      Get.snackbar(
        'Failed to load chats',
        msg,
        duration: const Duration(seconds: 5),
      );
    } finally {
      isLoadingChats.value = false;
    }
  }

  // ─── User search ────────────────────────────────────────────────────────────
  final searchResults = <UserEntity>[].obs;
  final isSearching = false.obs;
  final searchError = ''.obs;
  Timer? _searchDebounce;

  void searchUsers(String query) {
    _searchDebounce?.cancel();
    if (query.trim().length < 2) {
      searchResults.clear();
      searchError.value = '';
      isSearching.value = false;
      return;
    }
    isSearching.value = true;
    _searchDebounce = Timer(const Duration(milliseconds: 400), () async {
      try {
        final results = await _chatRepo.searchUsers(query.trim());
        searchResults.assignAll(results);
        searchError.value = '';
      } catch (e) {
        searchResults.clear();
        searchError.value = _extractError(e);
      } finally {
        isSearching.value = false;
      }
    });
  }

  Future<void> startChatWith(UserEntity user) async {
    try {
      final chat = await _chatRepo.getOrCreateChat(user.id);
      Get.back(); // close the bottom sheet
      await loadChats();
      // ChatPage._init() will call openChat — do NOT call it here too,
      // or messages will load twice and cause duplication.
      Get.toNamed(AppRoutes.chat, arguments: {'chatId': chat.id, 'chat': chat});
    } catch (e) {
      Get.snackbar('Error', _extractError(e));
    }
  }

  Future<void> openChat(String chatId) async {
    _currentChatId = chatId;
    currentChat.value = chats.firstWhereOrNull((c) => c.id == chatId);
    _currentUserId = await SecureStorageService.getUserId();
    _oldestMessageId = null;
    _hasMore = true;
    messages.clear();
    isLoadingMessages.value = true;

    _chatRepo.listenToTyping(chatId, _onTyping);
    _chatRepo.markSeen(chatId);

    // Immediately zero the unread badge in the list so it disappears
    // as soon as the user opens the chat (before any socket event fires).
    final chatIdx = chats.indexWhere((c) => c.id == chatId);
    if (chatIdx >= 0) {
      final old = chats[chatIdx];
      chats[chatIdx] = ChatEntity(
        id: old.id,
        participants: old.participants,
        lastMessage: old.lastMessage,
        unreadCount: 0,
        updatedAt: old.updatedAt,
      );
    }

    await loadMoreMessages();
  }

  Future<void> loadMoreMessages() async {
    if (!_hasMore || _currentChatId == null) return;
    isLoadingMessages.value = true;
    try {
      final result = await _getMessages(
        _currentChatId!,
        before: _oldestMessageId,
      );
      if (result.isEmpty) {
        _hasMore = false;
      } else {
        _oldestMessageId = result.first.id;
        // Prepend older messages
        messages.insertAll(0, result);
      }
    } catch (_) {
      // Show cached / ignore
    } finally {
      isLoadingMessages.value = false;
    }
  }

  Future<void> sendMessage(String content) async {
    if (content.trim().isEmpty || _currentChatId == null) return;

    final clientId = const Uuid().v4();

    // Optimistic message
    final optimistic = MessageEntity(
      id: clientId,
      chatId: _currentChatId!,
      senderId: _currentUserId ?? '',
      content: content,
      status: 'sending',
      createdAt: DateTime.now(),
      clientMessageId: clientId,
    );
    messages.add(optimistic);

    try {
      final sent = await _sendMessage(
        chatId: _currentChatId!,
        content: content,
        clientMessageId: clientId,
      );

      // Replace optimistic with server-confirmed message
      final idx = messages.indexWhere((m) => m.clientMessageId == clientId);
      if (idx >= 0) messages[idx] = sent;

      // Also update the chat list entry so the last message and
      // timestamp are correct when the user navigates back.
      final chatIdx = chats.indexWhere((c) => c.id == _currentChatId);
      if (chatIdx >= 0) {
        final old = chats[chatIdx];
        final updated = ChatEntity(
          id: old.id,
          participants: old.participants,
          lastMessage: sent,
          unreadCount: 0,
          updatedAt: DateTime.now(),
        );
        chats.removeAt(chatIdx);
        chats.insert(0, updated);
        if (currentChat.value?.id == updated.id) currentChat.value = updated;
      }
    } catch (e) {
      // Mark as failed — user can retry
      final idx = messages.indexWhere((m) => m.clientMessageId == clientId);
      if (idx >= 0) {
        final failed = messages[idx];
        messages[idx] = MessageEntity(
          id: failed.id,
          chatId: failed.chatId,
          senderId: failed.senderId,
          content: failed.content,
          status: 'error',
          createdAt: failed.createdAt,
          clientMessageId: failed.clientMessageId,
        );
      }
    }
  }

  void onUserTyping() {
    _chatRepo.emitTyping(_currentChatId!, true);
    _typingTimer?.cancel();
    _typingTimer = Timer(const Duration(seconds: 3), () {
      _chatRepo.emitTyping(_currentChatId!, false);
    });
  }

  void closeChat() {
    if (_currentChatId != null) {
      _chatRepo.stopListening(_currentChatId!);
      _chatRepo.emitTyping(_currentChatId!, false);
    }
    _typingTimer?.cancel();
    _currentChatId = null;
    // Defer the refresh to the next microtask so it never fires while the
    // widget tree is still locked during dispose(), which would cause:
    // "setState() or markNeedsBuild() called when widget tree was locked."
    Future.microtask(loadChats);
  }

  /// Single handler for ALL incoming socket messages.
  /// Called by the global listener registered in onInit.
  void _onGlobalMessage(MessageEntity msg) {
    // ── 1. Update the open chat's messages list ────────────────────────────
    if (msg.chatId == _currentChatId) {
      // Deduplicate: the sender receives both a socket-ack (which replaces the
      // optimistic message) AND a receive_message broadcast.  Skip if we
      // already have this server ID in the list.
      final alreadyPresent =
          msg.id.isNotEmpty && messages.any((m) => m.id == msg.id);
      if (!alreadyPresent) {
        messages.add(msg);
        incomingMessageSignal.value++; // notify ChatPage to scroll
      }
      _chatRepo.markSeen(_currentChatId!);
    }

    // ── 2. Update chat list in-place (works from any screen) ──────────────
    final idx = chats.indexWhere((c) => c.id == msg.chatId);
    if (idx >= 0) {
      final old = chats[idx];
      final updated = ChatEntity(
        id: old.id,
        participants: old.participants,
        lastMessage: msg,
        unreadCount: msg.chatId == _currentChatId ? 0 : old.unreadCount + 1,
        updatedAt: DateTime.now(),
      );
      chats.removeAt(idx);
      chats.insert(0, updated);
      if (currentChat.value?.id == updated.id) currentChat.value = updated;
    } else {
      // Completely new chat — need a full refresh to get participants etc.
      loadChats();
    }
  }

  void _onPresenceUpdate(String userId, bool isOnline) {
    if (userId.isEmpty) return;
    for (var i = 0; i < chats.length; i++) {
      final chat = chats[i];
      final pIdx = chat.participants.indexWhere((p) => p.id == userId);
      if (pIdx < 0) continue;

      final p = chat.participants[pIdx];
      final updatedP = UserEntity(
        id: p.id,
        name: p.name,
        email: p.email,
        phone: p.phone,
        avatar: p.avatar,
        bio: p.bio,
        isOnline: isOnline,
        lastSeen: isOnline ? null : DateTime.now(),
      );
      final newParticipants = List<UserEntity>.from(chat.participants)
        ..[pIdx] = updatedP;
      final updatedChat = ChatEntity(
        id: chat.id,
        participants: newParticipants,
        lastMessage: chat.lastMessage,
        unreadCount: chat.unreadCount,
        updatedAt: chat.updatedAt,
      );
      chats[i] = updatedChat;
      if (currentChat.value?.id == chat.id) currentChat.value = updatedChat;
    }
  }

  void _onTyping(String userId, bool typing) {
    if (userId != _currentUserId) {
      isTyping.value = typing;
    }
  }

  String _extractError(dynamic e) {
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map) {
        final msg = data['message'];
        if (msg is String && msg.isNotEmpty) return msg;
      }
      switch (e.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.connectionError:
          return 'Cannot reach server. Is the backend running?';
        default:
          return 'Request failed (${e.response?.statusCode ?? 'no response'})';
      }
    }
    return e.toString().replaceFirst('Exception: ', '');
  }

  @override
  void onClose() {
    closeChat();
    _heartbeatTimer?.cancel();
    _searchDebounce?.cancel();
    _chatRepo.stopListeningPresence();
    _chatRepo.stopListeningGlobalMessages();
    super.onClose();
  }
}
