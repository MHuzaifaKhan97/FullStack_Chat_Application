const MessageRepository = require('./message.repository');
const ChatRepository = require('../chats/chat.repository');
const ChatService = require('../chats/chat.service');
const NotificationService = require('../notifications/notification.service');
const UserRepository = require('../users/user.repository');
const { isUserOnline } = require('../../config/redis');
const { NotFoundError, ForbiddenError } = require('../../shared/utils/errors');
const { MESSAGE_TYPE, MESSAGE_STATUS } = require('./message.model');

class MessageService {
  async getMessages(chatId, userId, { limit = 30, before = null } = {}) {
    await ChatService.assertMembership(chatId, userId);
    return MessageRepository.findByChatId(chatId, { limit, before });
  }

  /**
   * Persist a new message. Called from both REST (rare) and Socket handler.
   * Returns the saved message + triggers FCM if recipient is offline.
   */
  async sendMessage({ chatId, senderId, content, type = MESSAGE_TYPE.TEXT, clientMessageId }) {
    // Deduplication: if this clientMessageId already exists, return existing msg
    if (clientMessageId) {
      const existing = await MessageRepository.findByClientMessageId(clientMessageId);
      if (existing) return { message: existing, isDuplicate: true };
    }

    await ChatService.assertMembership(chatId, senderId);

    const message = await MessageRepository.create({
      chatId,
      senderId,
      content,
      type,
      status: MESSAGE_STATUS.SENT,
      clientMessageId: clientMessageId || undefined,
    });

    // Update chat's lastMessage + bump recipient's unread count
    const chat = await ChatRepository.findById(chatId);
    const recipientId = chat.participants.find(
      (p) => p._id.toString() !== senderId.toString()
    )?._id;

    if (recipientId) {
      await ChatRepository.updateLastMessage(chatId, message._id, recipientId);

      // Push notification if recipient is offline
      const online = await isUserOnline(recipientId.toString());
      if (!online) {
        const sender = await UserRepository.findById(senderId);
        await NotificationService.sendNewMessageNotification(recipientId.toString(), {
          senderName: sender?.name || 'Someone',
          messagePreview: type === MESSAGE_TYPE.TEXT ? content : '📷 Image',
          chatId,
          senderId,
        });
      }
    }

    return { message, isDuplicate: false };
  }

  async markSeen(chatId, userId) {
    await ChatService.assertMembership(chatId, userId);
    await MessageRepository.markSeen(chatId, userId);
    await ChatRepository.clearUnread(chatId, userId);
  }

  async markDelivered(chatId, userId) {
    await ChatService.assertMembership(chatId, userId);
    await MessageRepository.markDelivered(chatId, userId);
  }
}

module.exports = new MessageService();
