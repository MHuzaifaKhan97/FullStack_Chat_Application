const mongoose = require('mongoose');

const chatSchema = new mongoose.Schema(
  {
    participants: [
      {
        type: mongoose.Schema.Types.ObjectId,
        ref: 'User',
        required: true,
      },
    ],
    lastMessage: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Message',
      default: null,
    },
    // Per-participant unread counts: { userId: count }
    unreadCounts: {
      type: Map,
      of: Number,
      default: {},
    },
    // Soft-delete per participant — if a userId is in this set, they've cleared the chat
    deletedFor: [
      {
        type: mongoose.Schema.Types.ObjectId,
        ref: 'User',
      },
    ],
    isActive: {
      type: Boolean,
      default: true,
    },
  },
  { timestamps: true }
);

// ─── Indexes ─────────────────────────────────────────────────────────────────
chatSchema.index({ participants: 1 });
// Quickly look up the chat between two specific users
chatSchema.index({ participants: 1, updatedAt: -1 });

// ─── Ensure max 2 participants for 1:1 chats ─────────────────────────────
chatSchema.pre('save', function (next) {
  if (this.participants.length !== 2) {
    return next(new Error('A chat must have exactly 2 participants'));
  }
  // Prevent duplicate participants
  const unique = new Set(this.participants.map(String));
  if (unique.size !== 2) {
    return next(new Error('Participants must be two different users'));
  }
  next();
});

module.exports = mongoose.model('Chat', chatSchema);
