const mongoose = require('mongoose');

const deviceSchema = new mongoose.Schema(
  {
    userId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
      index: true,
    },
    fcmToken: {
      type: String,
      required: true,
    },
    platform: {
      type: String,
      enum: ['android', 'ios', 'web'],
      required: true,
    },
    deviceModel: {
      type: String,
      default: 'Unknown',
    },
    appVersion: {
      type: String,
      default: null,
    },
    isActive: {
      type: Boolean,
      default: true,
    },
    lastActiveAt: {
      type: Date,
      default: Date.now,
    },
  },
  { timestamps: true }
);

// ─── Indexes ─────────────────────────────────────────────────────────────────
deviceSchema.index({ userId: 1, platform: 1 });
deviceSchema.index({ fcmToken: 1 }, { unique: true }); // one token per device globally
deviceSchema.index({ isActive: 1 });

module.exports = mongoose.model('Device', deviceSchema);
