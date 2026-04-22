import '../../domain/entities/chat_entity.dart';
import '../../../auth/data/models/user_model.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../../../../core/storage/secure_storage.dart';

class MessageModel extends MessageEntity {
  const MessageModel({
    required super.id,
    required super.chatId,
    required super.senderId,
    required super.content,
    super.type,
    super.status,
    required super.createdAt,
    super.clientMessageId,
    super.isDeleted,
  });

  factory MessageModel.fromJson(Map<String, dynamic> json) {
    return MessageModel(
      id: json['_id']?.toString() ?? '',
      // chatId may be missing when message is a populated lastMessage field
      // (the chat's own _id is used as fallback and filled by ChatModel)
      chatId: json['chatId']?.toString() ?? '',
      senderId: (json['senderId'] is Map)
          ? (json['senderId'] as Map)['_id']?.toString() ?? ''
          : json['senderId']?.toString() ?? '',
      content: json['content']?.toString() ?? '',
      type: json['type'] as String? ?? 'text',
      status: json['status'] as String? ?? 'sent',
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
      clientMessageId: json['clientMessageId'] as String?,
      isDeleted: json['isDeleted'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    '_id': id,
    'chatId': chatId,
    'senderId': senderId,
    'content': content,
    'type': type,
    'status': status,
    'createdAt': createdAt.toIso8601String(),
    'clientMessageId': clientMessageId,
  };

  MessageModel copyWith({String? status}) {
    return MessageModel(
      id: id,
      chatId: chatId,
      senderId: senderId,
      content: content,
      type: type,
      status: status ?? this.status,
      createdAt: createdAt,
      clientMessageId: clientMessageId,
      isDeleted: isDeleted,
    );
  }
}

class ChatModel extends ChatEntity {
  const ChatModel({
    required super.id,
    required super.participants,
    super.lastMessage,
    super.unreadCount,
    required super.updatedAt,
  });

  factory ChatModel.fromJson(Map<String, dynamic> json) {
    final participants = (json['participants'] as List)
        .map((p) => UserModel.fromJson(p as Map<String, dynamic>) as UserEntity)
        .toList();

    final chatId = json['_id']?.toString() ?? '';

    MessageEntity? lastMsg;
    if (json['lastMessage'] != null && json['lastMessage'] is Map) {
      final msgJson = Map<String, dynamic>.from(json['lastMessage'] as Map);
      // Backend's lastMessage populate omits chatId — fill it in.
      msgJson['chatId'] ??= chatId;
      lastMsg = MessageModel.fromJson(msgJson);
    }

    // unreadCounts is a map of { userId: count } from the server.
    // Use the cached userId to read our own count synchronously.
    final myId = SecureStorageService.cachedUserId;
    int unread = 0;
    final counts = json['unreadCounts'];
    if (myId != null && counts is Map) {
      unread = (counts[myId] as num?)?.toInt() ?? 0;
    }

    return ChatModel(
      id: chatId,
      participants: participants,
      lastMessage: lastMsg,
      unreadCount: unread,
      updatedAt:
          DateTime.tryParse(json['updatedAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}
