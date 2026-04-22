const { Message } = require('./message.model');
const mongoose = require('mongoose');

class MessageRepository {
  /**
   * Cursor-based pagination — returns messages older than `before` _id.
   */
  async findByChatId(chatId, { limit = 30, before = null } = {}) {
    const query = {
      chatId: new mongoose.Types.ObjectId(chatId),
      isDeleted: false,
    };

    if (before) {
      query._id = { $lt: new mongoose.Types.ObjectId(before) };
    }

    return Message.find(query)
      .sort({ _id: -1 })
      .limit(limit)
      .populate('senderId', 'name avatar')
      .lean();
  }

  create(data) {
    const msg = new Message(data);
    return msg.save();
  }

  findById(id) {
    return Message.findById(id).lean();
  }

  findByClientMessageId(clientMessageId) {
    return Message.findOne({ clientMessageId }).lean();
  }

  /**
   * Mark all unread messages in a chat as delivered for a recipient.
   */
  markDelivered(chatId, recipientId) {
    return Message.updateMany(
      {
        chatId: new mongoose.Types.ObjectId(chatId),
        senderId: { $ne: new mongoose.Types.ObjectId(recipientId) },
        status: 'sent',
      },
      { $set: { status: 'delivered' } }
    );
  }

  /**
   * Mark all delivered messages in a chat as seen by a user.
   */
  markSeen(chatId, userId) {
    return Message.updateMany(
      {
        chatId: new mongoose.Types.ObjectId(chatId),
        senderId: { $ne: new mongoose.Types.ObjectId(userId) },
        status: { $in: ['sent', 'delivered'] },
      },
      { $set: { status: 'seen' } }
    );
  }

  updateStatus(messageId, status) {
    return Message.findByIdAndUpdate(messageId, { status }, { new: true }).lean();
  }

  softDelete(messageId, userId) {
    return Message.findByIdAndUpdate(
      messageId,
      { $addToSet: { deletedFor: userId } },
      { new: true }
    ).lean();
  }

  /**
   * Get count of unread messages in a chat for a user.
   */
  countUnread(chatId, userId) {
    return Message.countDocuments({
      chatId: new mongoose.Types.ObjectId(chatId),
      senderId: { $ne: new mongoose.Types.ObjectId(userId) },
      status: { $in: ['sent', 'delivered'] },
    });
  }
}

module.exports = new MessageRepository();
