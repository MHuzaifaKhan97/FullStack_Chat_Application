import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:uuid/uuid.dart';

import '../../domain/entities/chat_entity.dart';
import '../../domain/repositories/chat_repository.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../../../auth/data/models/user_model.dart';
import '../datasources/chat_remote_datasource.dart';
import '../datasources/chat_local_datasource.dart';
import '../models/chat_model.dart';
import '../../../../core/services/socket_service.dart';

class ChatRepositoryImpl implements ChatRepository {
  final ChatRemoteDataSource remote;
  final ChatLocalDataSource local;
  final SocketService socketService;

  ChatRepositoryImpl({
    required this.remote,
    required this.local,
    required this.socketService,
  });

  @override
  Future<List<ChatEntity>> getChats({String? before}) async {
    final raw = await remote.getChats(before: before);
    return raw.map((j) => ChatModel.fromJson(j)).toList();
  }

  @override
  Future<List<MessageEntity>> getMessages(
    String chatId, {
    String? before,
  }) async {
    try {
      final raw = await remote.getMessages(chatId, before: before);
      final messages = raw.map((j) => MessageModel.fromJson(j)).toList();
      // Cache locally for offline use
      local.cacheMessages(chatId, raw);
      return messages;
    } catch (_) {
      // Fallback to local cache
      final cached = local.getCachedMessages(chatId);
      return cached.map((j) => MessageModel.fromJson(j)).toList();
    }
  }

  @override
  Future<ChatEntity> getOrCreateChat(String userId) async {
    final raw = await remote.getOrCreateChat(userId);
    return ChatModel.fromJson(raw);
  }

  @override
  Future<List<UserEntity>> searchUsers(String query) async {
    final raw = await remote.searchUsers(query);
    return raw.map((j) => UserModel.fromJson(j)).toList();
  }

  @override
  Future<MessageEntity> sendMessage({
    required String chatId,
    required String content,
    String type = 'text',
    String? clientMessageId,
  }) async {
    final msgId = clientMessageId ?? const Uuid().v4();

    final completer = Future<MessageEntity>(() async {
      final result = await _emitViaSocket(
        chatId: chatId,
        content: content,
        type: type,
        clientMessageId: msgId,
      );
      return result;
    });

    return completer;
  }

  Future<MessageEntity> _emitViaSocket({
    required String chatId,
    required String content,
    required String type,
    required String clientMessageId,
  }) async {
    // Save to pending queue for offline retry
    local.savePendingMessage({
      'chatId': chatId,
      'content': content,
      'type': type,
      'clientMessageId': clientMessageId,
    });

    final completer = _SocketAckCompleter<MessageEntity>();

    socketService.emit(
      'send_message',
      {
        'chatId': chatId,
        'content': content,
        'type': type,
        'clientMessageId': clientMessageId,
      },
      ack: (ackData) {
        if (ackData['success'] == true) {
          final msg = MessageModel.fromJson(
            ackData['message'] as Map<String, dynamic>,
          );
          local.removePendingMessage(clientMessageId);
          completer.complete(msg);
        } else {
          completer.completeError(Exception(ackData['error'] ?? 'Send failed'));
        }
      },
    );

    return completer.future;
  }

  @override
  void listenToGlobalMessages(Function(MessageEntity) onMessage) {
    // Remove any stale handler before registering a fresh one.
    socketService.off('receive_message');
    socketService.on('receive_message', (data) {
      try {
        // socket.io-client-dart may deliver data as a raw Map or wrapped
        // in a List<dynamic> depending on the library version.
        final payload = data is List ? data.first : data;
        final msgMap = Map<String, dynamic>.from(payload['message'] as Map);
        final msg = MessageModel.fromJson(msgMap);
        onMessage(msg);
      } catch (e) {
        debugPrint('[Socket] receive_message parse error: $e  |  raw: $data');
      }
    });
  }

  @override
  void stopListeningGlobalMessages() {
    socketService.off('receive_message');
  }

  // No-op — the global listener registered in listenToGlobalMessages handles
  // all incoming messages, so per-chat registration is not needed.
  @override
  void listenToMessages(String chatId, Function(MessageEntity) onMessage) {}

  @override
  void listenToPresence(Function(String userId, bool isOnline) onPresence) {
    socketService.on('user:online', (data) {
      onPresence(data['userId']?.toString() ?? '', true);
    });
    socketService.on('user:offline', (data) {
      onPresence(data['userId']?.toString() ?? '', false);
    });
    socketService.on('contacts:online', (data) {
      final ids = (data['onlineUsers'] as List? ?? []).cast<String>();
      for (final id in ids) {
        onPresence(id, true);
      }
    });
  }

  @override
  void stopListeningPresence() {
    socketService.off('user:online');
    socketService.off('user:offline');
    socketService.off('contacts:online');
  }

  @override
  void listenToTyping(String chatId, Function(String, bool) onTyping) {
    socketService.on(
      'typing',
      (data) => onTyping(data['userId'] as String, true),
    );
    socketService.on(
      'stop_typing',
      (data) => onTyping(data['userId'] as String, false),
    );
  }

  @override
  void emitTyping(String chatId, bool isTyping) {
    socketService.emit(isTyping ? 'typing' : 'stop_typing', {'chatId': chatId});
  }

  @override
  void markSeen(String chatId) {
    socketService.emit('message_seen', {'chatId': chatId});
  }

  @override
  void stopListening(String chatId) {
    // receive_message is a global listener — do NOT remove it here.
    socketService.off('typing');
    socketService.off('stop_typing');
  }
}

// Thin wrapper so callers stay the same
class _SocketAckCompleter<T> {
  final _inner = Completer<T>();
  Future<T> get future => _inner.future;
  void complete(T value) {
    if (!_inner.isCompleted) _inner.complete(value);
  }

  void completeError(Object error) {
    if (!_inner.isCompleted) _inner.completeError(error);
  }
}
