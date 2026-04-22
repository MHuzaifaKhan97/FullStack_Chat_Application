const { body } = require('express-validator');
const AuthService = require('./auth.service');
const asyncHandler = require('../../shared/utils/asyncHandler');
const { sendSuccess, sendCreated } = require('../../shared/utils/response');

// ─── Validation chains ────────────────────────────────────────────────────────

const registerValidators = [
  body('name').trim().notEmpty().withMessage('Name is required').isLength({ min: 2, max: 50 }),
  body('email').optional().isEmail().normalizeEmail().withMessage('Invalid email'),
  body('phone').optional().matches(/^\+?[1-9]\d{7,14}$/).withMessage('Invalid phone number'),
  body('password').isLength({ min: 8 }).withMessage('Password must be at least 8 characters'),
  body().custom((_, { req }) => {
    if (!req.body.email && !req.body.phone) {
      throw new Error('Either email or phone is required');
    }
    return true;
  }),
];

const loginValidators = [
  body('identifier').notEmpty().withMessage('Email or phone is required'),
  body('password').notEmpty().withMessage('Password is required'),
];

const refreshValidators = [
  body('refreshToken').notEmpty().withMessage('Refresh token is required'),
];

// ─── Controller ───────────────────────────────────────────────────────────────

const register = asyncHandler(async (req, res) => {
  const { name, email, phone, password } = req.body;
  const result = await AuthService.register({ name, email, phone, password });
  sendCreated(res, result, 'Registration successful');
});

const login = asyncHandler(async (req, res) => {
  const { identifier, password, fcmToken, platform, deviceModel, appVersion } = req.body;
  const result = await AuthService.login({
    identifier,
    password,
    fcmToken,
    platform,
    deviceModel,
    appVersion,
  });
  sendSuccess(res, result, 'Login successful');
});

const refreshTokens = asyncHandler(async (req, res) => {
  const { refreshToken } = req.body;
  const result = await AuthService.refreshTokens(refreshToken);
  sendSuccess(res, result, 'Tokens refreshed');
});

const logout = asyncHandler(async (req, res) => {
  const { refreshToken, fcmToken, userId } = req.body;
  // req.user may be undefined if called without authenticate middleware
  const resolvedUserId = req.user?._id || userId;
  await AuthService.logout(refreshToken, resolvedUserId, fcmToken);
  sendSuccess(res, {}, 'Logged out');
});

const me = asyncHandler(async (req, res) => {
  sendSuccess(res, { user: req.user }, 'Profile fetched');
});

module.exports = {
  register,
  login,
  refreshTokens,
  logout,
  me,
  registerValidators,
  loginValidators,
  refreshValidators,
};
