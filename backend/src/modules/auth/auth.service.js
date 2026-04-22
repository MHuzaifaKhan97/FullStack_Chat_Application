const jwt = require('jsonwebtoken');
const crypto = require('crypto');
const config = require('../../config');
const UserRepository = require('../users/user.repository');
const DeviceRepository = require('../devices/device.repository');
const RefreshToken = require('./refresh_token.model');
const {
  UnauthorizedError,
  ConflictError,
  NotFoundError,
} = require('../../shared/utils/errors');

// ─── Token helpers ───────────────────────────────────────────────────────────

const generateAccessToken = (userId) =>
  jwt.sign({ userId: userId.toString() }, config.jwt.accessSecret, {
    expiresIn: config.jwt.accessExpiresIn,
  });

const generateRefreshToken = (userId) => {
  const token = crypto.randomBytes(40).toString('hex');
  return { token, userId: userId.toString() };
};

const storeRefreshToken = async (userId, token) => {
  const expiresAt = new Date(Date.now() + 7 * 24 * 60 * 60 * 1000);
  await RefreshToken.create({ token, userId, expiresAt });
};

const revokeRefreshToken = async (token) => {
  await RefreshToken.deleteOne({ token });
};

const verifyRefreshToken = async (token) => {
  const doc = await RefreshToken.findOne({ token, expiresAt: { $gt: new Date() } });
  return doc ? doc.userId.toString() : null;
};

const REFRESH_PREFIX = ''; // kept for compatibility — unused without Redis

// ─── Auth service ─────────────────────────────────────────────────────────────

class AuthService {
  async register({ name, email, phone, password }) {
    // Uniqueness checks
    if (email) {
      const exists = await UserRepository.existsByEmail(email);
      if (exists) throw new ConflictError('Email already registered');
    }
    if (phone) {
      const exists = await UserRepository.existsByPhone(phone);
      if (exists) throw new ConflictError('Phone already registered');
    }

    const user = await UserRepository.create({ name, email, phone, password });

    const accessToken = generateAccessToken(user._id);
    const { token: refreshToken } = generateRefreshToken(user._id);
    await storeRefreshToken(user._id, refreshToken);

    return { user: user.toPublicProfile(), accessToken, refreshToken };
  }

  async login({ identifier, password, fcmToken, platform, deviceModel, appVersion }) {
    const user = await UserRepository.findByEmailOrPhone(identifier, true);
    if (!user) throw new UnauthorizedError('Invalid credentials');
    if (!user.isActive) throw new UnauthorizedError('Account deactivated');

    const isMatch = await user.comparePassword(password);
    if (!isMatch) throw new UnauthorizedError('Invalid credentials');

    // Update online status
    await UserRepository.setOnlineStatus(user._id, true);

    // Register / refresh device token
    if (fcmToken && platform) {
      await DeviceRepository.upsert({
        userId: user._id,
        fcmToken,
        platform,
        deviceModel,
        appVersion,
      });
    }

    const accessToken = generateAccessToken(user._id);
    const { token: refreshToken } = generateRefreshToken(user._id);
    await storeRefreshToken(user._id, refreshToken);

    return { user: user.toPublicProfile(), accessToken, refreshToken };
  }

  async refreshTokens(oldRefreshToken) {
    const userId = await verifyRefreshToken(oldRefreshToken);
    if (!userId) throw new UnauthorizedError('Invalid or expired refresh token');

    const user = await UserRepository.findById(userId);
    if (!user) throw new NotFoundError('User');
    if (!user.isActive) throw new UnauthorizedError('Account deactivated');

    // Rotate: revoke old, issue new
    await revokeRefreshToken(oldRefreshToken);
    const accessToken = generateAccessToken(user._id);
    const { token: newRefreshToken } = generateRefreshToken(user._id);
    await storeRefreshToken(user._id, newRefreshToken);

    return { accessToken, refreshToken: newRefreshToken };
  }

  async logout(refreshToken, userId, fcmToken) {
    // Resolve userId from the refresh token when not passed directly
    // (supports logout without a valid access token)
    let resolvedUserId = userId;
    if (!resolvedUserId && refreshToken) {
      resolvedUserId = await verifyRefreshToken(refreshToken);
    }
    if (refreshToken) await revokeRefreshToken(refreshToken);
    if (fcmToken) await DeviceRepository.deactivateByToken(fcmToken);
    if (resolvedUserId) {
      await UserRepository.setOnlineStatus(resolvedUserId, false);
    }
  }
}

module.exports = new AuthService();
