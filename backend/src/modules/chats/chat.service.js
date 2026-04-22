const ChatRepository = require('./chat.repository');
const MessageRepository = require('../messages/message.repository');
const UserRepository = require('../users/user.repository');
const { NotFoundError, ForbiddenError } = require('../../shared/utils/errors');

class ChatService {
  /**
   * Get or create a 1:1 chat between two users.
   */
  async getOrCreateChat(currentUserId, otherUserId) {
    if (currentUserId.toString() === otherUserId.toString()) {
      throw new ForbiddenError('Cannot create a chat with yourself');
    }

    const otherUser = await UserRepository.findById(otherUserId);
    if (!otherUser) throw new NotFoundError('User');

    let chat = await ChatRepository.findBetweenUsers(currentUserId, otherUserId);
    if (!chat) {
      chat = await ChatRepository.create([currentUserId, otherUserId]);
    }

    return ChatRepository.findById(chat._id);
  }

  async getChatList(userId, { limit = 30, before = null } = {}) {
    return ChatRepository.findByUserId(userId, limit, before);
  }

  async getChatById(chatId, userId) {
    const chat = await ChatRepository.findById(chatId);
    if (!chat) throw new NotFoundError('Chat');

    const isMember = chat.participants.some(
      (p) => p._id.toString() === userId.toString()
    );
    if (!isMember) throw new ForbiddenError('Access denied');

    return chat;
  }

  async assertMembership(chatId, userId) {
    const isMember = await ChatRepository.isMember(chatId, userId);
    if (!isMember) throw new ForbiddenError('Not a participant of this chat');
  }
}

module.exports = new ChatService();
