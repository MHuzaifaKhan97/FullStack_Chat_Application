const { param, body, query } = require('express-validator');
const ChatService = require('./chat.service');
const asyncHandler = require('../../shared/utils/asyncHandler');
const { sendSuccess, sendCreated } = require('../../shared/utils/response');

const createChatValidators = [
  body('userId').notEmpty().isMongoId().withMessage('Valid userId is required'),
];

const getChatListValidators = [
  query('limit').optional().isInt({ min: 1, max: 50 }).toInt(),
  query('before').optional().isISO8601(),
];

const getChatList = asyncHandler(async (req, res) => {
  const { limit, before } = req.query;
  const chats = await ChatService.getChatList(req.user._id, { limit, before });
  sendSuccess(res, { chats });
});

const getOrCreateChat = asyncHandler(async (req, res) => {
  const { userId } = req.body;
  const chat = await ChatService.getOrCreateChat(req.user._id, userId);
  sendCreated(res, { chat }, 'Chat ready');
});

const getChatById = asyncHandler(async (req, res) => {
  const chat = await ChatService.getChatById(req.params.chatId, req.user._id);
  sendSuccess(res, { chat });
});

module.exports = {
  getChatList,
  getOrCreateChat,
  getChatById,
  createChatValidators,
  getChatListValidators,
};
