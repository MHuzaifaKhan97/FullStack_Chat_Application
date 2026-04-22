import '../../../auth/domain/entities/user_entity.dart';

class MessageEntity {
  final String id;
  final String chatId;
  final String senderId;
  final String content;
  final String type; // text | image
  final String status; // sent | delivered | seen
  final DateTime createdAt;
  final String? clientMessageId;
  final bool isDeleted;

  const MessageEntity({
    required this.id,
    required this.chatId,
    required this.senderId,
    required this.content,
    this.type = 'text',
    this.status = 'sent',
    required this.createdAt,
    this.clientMessageId,
    this.isDeleted = false,
  });

  bool get isSent => status == 'sent';
  bool get isDelivered => status == 'delivered';
  bool get isSeen => status == 'seen';
}

class ChatEntity {
  final String id;
  final List<UserEntity> participants;
  final MessageEntity? lastMessage;
  final int unreadCount;
  final DateTime updatedAt;

  const ChatEntity({
    required this.id,
    required this.participants,
    this.lastMessage,
    this.unreadCount = 0,
    required this.updatedAt,
  });
}
