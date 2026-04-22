const DeviceRepository = require('./device.repository');

/**
 * POST /api/v1/devices/register
 * Body: { fcmToken, platform, deviceModel?, appVersion? }
 */
const registerDevice = async (req, res, next) => {
  try {
    const { fcmToken, platform, deviceModel, appVersion } = req.body;

    if (!fcmToken || !platform) {
      return res.status(400).json({
        success: false,
        message: 'fcmToken and platform are required',
      });
    }

    await DeviceRepository.upsert({
      userId: req.user._id,
      fcmToken,
      platform,
      deviceModel,
      appVersion,
    });

    return res.status(200).json({ success: true, message: 'Device registered' });
  } catch (err) {
    next(err);
  }
};

module.exports = { registerDevice };
