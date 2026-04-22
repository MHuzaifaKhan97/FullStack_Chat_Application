import '../repositories/chat_repository.dart';
import '../entities/chat_entity.dart';

class GetChatsUseCase {
  final ChatRepository _repo;
  GetChatsUseCase(this._repo);
  Future<List<ChatEntity>> call({String? before}) =>
      _repo.getChats(before: before);
}

class GetMessagesUseCase {
  final ChatRepository _repo;
  GetMessagesUseCase(this._repo);
  Future<List<MessageEntity>> call(String chatId, {String? before}) =>
      _repo.getMessages(chatId, before: before);
}

class SendMessageUseCase {
  final ChatRepository _repo;
  SendMessageUseCase(this._repo);
  Future<MessageEntity> call({
    required String chatId,
    required String content,
    String type = 'text',
    String? clientMessageId,
  }) => _repo.sendMessage(
    chatId: chatId,
    content: content,
    type: type,
    clientMessageId: clientMessageId,
  );
}
