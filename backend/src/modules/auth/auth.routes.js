const express = require('express');
const router = express.Router();
const {
  register,
  login,
  refreshTokens,
  logout,
  me,
  registerValidators,
  loginValidators,
  refreshValidators,
} = require('./auth.controller');
const { validate } = require('../../shared/middleware/validate');
const { authenticate } = require('../../shared/middleware/auth.middleware');
const { authLimiter } = require('../../shared/middleware/rateLimiter');

router.post('/register', authLimiter, registerValidators, validate, register);
router.post('/login', authLimiter, loginValidators, validate, login);
router.post('/refresh', refreshValidators, validate, refreshTokens);
router.post('/logout', logout); // No auth required — refresh token revoked by value
router.get('/me', authenticate, me);

module.exports = router;
