const express = require('express');
const router = express.Router();
const { authenticate } = require('../../shared/middleware/auth.middleware');
const { validate } = require('../../shared/middleware/validate');
const {
  getProfile,
  getUserById,
  updateProfile,
  searchUsers,
  updateProfileValidators,
} = require('./user.controller');

router.get('/me', authenticate, getProfile);
router.put('/me', authenticate, updateProfileValidators, validate, updateProfile);
router.get('/search', authenticate, searchUsers);
router.get('/:userId', authenticate, getUserById);

module.exports = router;
