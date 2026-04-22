const { param, query } = require('express-validator');
const MessageService = require('./message.service');
const asyncHandler = require('../../shared/utils/asyncHandler');
const { sendSuccess } = require('../../shared/utils/response');

const getMessagesValidators = [
  param('chatId').isMongoId().withMessage('Invalid chatId'),
  query('limit').optional().isInt({ min: 1, max: 50 }).toInt(),
  query('before').optional().isMongoId().withMessage('before must be a valid message ID'),
];

const getMessages = asyncHandler(async (req, res) => {
  const { chatId } = req.params;
  const { limit, before } = req.query;
  const messages = await MessageService.getMessages(chatId, req.user._id, { limit, before });

  // Return in chronological order for the client
  const ordered = [...messages].reverse();
  sendSuccess(res, {
    messages: ordered,
    hasMore: messages.length === (limit || 30),
    nextCursor: messages.length ? messages[messages.length - 1]._id : null,
  });
});

module.exports = { getMessages, getMessagesValidators };
