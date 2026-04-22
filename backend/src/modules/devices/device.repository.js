const Device = require('./device.model');

class DeviceRepository {
  /**
   * Upsert device token — one token per fcmToken globally.
   */
  async upsert({ userId, fcmToken, platform, deviceModel, appVersion }) {
    return Device.findOneAndUpdate(
      { fcmToken },
      {
        userId,
        fcmToken,
        platform,
        deviceModel: deviceModel || 'Unknown',
        appVersion: appVersion || null,
        isActive: true,
        lastActiveAt: new Date(),
      },
      { upsert: true, new: true }
    );
  }

  findByUserId(userId) {
    return Device.find({ userId, isActive: true }).lean();
  }

  getActiveTokensByUserId(userId) {
    return Device.find({ userId, isActive: true }, 'fcmToken platform').lean();
  }

  deactivateByToken(fcmToken) {
    return Device.findOneAndUpdate({ fcmToken }, { isActive: false }, { new: true });
  }

  deactivateAllForUser(userId) {
    return Device.updateMany({ userId }, { isActive: false });
  }
}

module.exports = new DeviceRepository();
