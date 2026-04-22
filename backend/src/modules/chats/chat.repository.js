const Chat = require('./chat.model');
const mongoose = require('mongoose');

class ChatRepository {
  /**
   * Find existing 1:1 chat between two users.
   */
  findBetweenUsers(userAId, userBId) {
    return Chat.findOne({
      participants: {
        $all: [
          new mongoose.Types.ObjectId(userAId),
          new mongoose.Types.ObjectId(userBId),
        ],
        $size: 2,
      },
    });
  }

  findById(chatId) {
    return Chat.findById(chatId)
      .populate('participants', 'name avatar isOnline lastSeen')
      .populate('lastMessage')
      .lean();
  }

  create(participants) {
    const chat = new Chat({ participants });
    return chat.save();
  }

  /**
   * Get all chats for a user, sorted by last message time.
   */
  findByUserId(userId, limit = 30, before = null) {
    const query = {
      participants: new mongoose.Types.ObjectId(userId),
      isActive: true,
      deletedFor: { $ne: new mongoose.Types.ObjectId(userId) },
    };

    if (before) query.updatedAt = { $lt: new Date(before) };

    return Chat.find(query)
      .populate('participants', 'name avatar isOnline lastSeen')
      .populate({
        path: 'lastMessage',
        select: 'content type status createdAt senderId',
      })
      .sort({ updatedAt: -1 })
      .limit(limit)
      .lean();
  }

  updateLastMessage(chatId, messageId, recipientId) {
    return Chat.findByIdAndUpdate(
      chatId,
      {
        lastMessage: messageId,
        $inc: { [`unreadCounts.${recipientId}`]: 1 },
        updatedAt: new Date(),
      },
      { new: true }
    );
  }

  clearUnread(chatId, userId) {
    return Chat.findByIdAndUpdate(
      chatId,
      { $set: { [`unreadCounts.${userId}`]: 0 } },
      { new: true }
    );
  }

  isMember(chatId, userId) {
    return Chat.exists({
      _id: chatId,
      participants: new mongoose.Types.ObjectId(userId),
    });
  }
}

module.exports = new ChatRepository();
