const express = require('express');
const router = express.Router();
const { authenticate } = require('../../shared/middleware/auth.middleware');
const { validate } = require('../../shared/middleware/validate');
const {
  getChatList,
  getOrCreateChat,
  getChatById,
  createChatValidators,
  getChatListValidators,
} = require('./chat.controller');
const { getMessages, getMessagesValidators } = require('../messages/message.controller');

router.get('/', authenticate, getChatListValidators, validate, getChatList);
router.post('/', authenticate, createChatValidators, validate, getOrCreateChat);
router.get('/:chatId', authenticate, getChatById);
router.get('/:chatId/messages', authenticate, getMessagesValidators, validate, getMessages);

module.exports = router;
