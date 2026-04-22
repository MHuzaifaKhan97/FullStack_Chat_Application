import '../entities/chat_entity.dart';
import '../../../auth/domain/entities/user_entity.dart';

abstract class ChatRepository {
  Future<List<ChatEntity>> getChats({String? before});
  Future<List<MessageEntity>> getMessages(String chatId, {String? before});
  Future<ChatEntity> getOrCreateChat(String userId);
  Future<List<UserEntity>> searchUsers(String query);
  Future<MessageEntity> sendMessage({
    required String chatId,
    required String content,
    String type,
    String? clientMessageId,
  });
  void listenToPresence(Function(String userId, bool isOnline) onPresence);
  void stopListeningPresence();
  // Global listener — registered once in controller.onInit, handles all chats.
  void listenToGlobalMessages(Function(MessageEntity) onMessage);
  void stopListeningGlobalMessages();
  void listenToMessages(String chatId, Function(MessageEntity) onMessage);
  void listenToTyping(
    String chatId,
    Function(String userId, bool isTyping) onTyping,
  );
  void emitTyping(String chatId, bool isTyping);
  void markSeen(String chatId);
  void stopListening(String chatId);
}
