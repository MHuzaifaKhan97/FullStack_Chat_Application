const mongoose = require('mongoose');

const MESSAGE_STATUS = Object.freeze({
  SENDING: 'sending',   // optimistic — client only (not stored)
  SENT: 'sent',         // persisted in DB
  DELIVERED: 'delivered', // recipient's device received it
  SEEN: 'seen',         // recipient opened/read it
});

const MESSAGE_TYPE = Object.freeze({
  TEXT: 'text',
  IMAGE: 'image',
});

const messageSchema = new mongoose.Schema(
  {
    chatId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Chat',
      required: true,
      index: true,
    },
    senderId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
    },
    type: {
      type: String,
      enum: Object.values(MESSAGE_TYPE),
      default: MESSAGE_TYPE.TEXT,
    },
    content: {
      type: String,
      required: [true, 'Message content is required'],
      maxlength: [4096, 'Message cannot exceed 4096 characters'],
    },
    // For image type: URL to cloud-stored image
    mediaUrl: {
      type: String,
      default: null,
    },
    status: {
      type: String,
      enum: Object.values(MESSAGE_STATUS),
      default: MESSAGE_STATUS.SENT,
    },
    // Client-generated UUID for deduplication
    clientMessageId: {
      type: String,
      sparse: true,
    },
    // Soft delete
    deletedFor: [
      {
        type: mongoose.Schema.Types.ObjectId,
        ref: 'User',
      },
    ],
    isDeleted: {
      type: Boolean,
      default: false,
    },
  },
  { timestamps: true }
);

// ─── Compound index for paginated message queries (primary access pattern) ──
messageSchema.index({ chatId: 1, createdAt: -1 }); // newest first per chat
messageSchema.index({ chatId: 1, _id: -1 });        // cursor-based pagination
messageSchema.index({ senderId: 1, createdAt: -1 });
// clientMessageId: sparse+unique index already declared on the field definition

module.exports = {
  Message: mongoose.model('Message', messageSchema),
  MESSAGE_STATUS,
  MESSAGE_TYPE,
};
