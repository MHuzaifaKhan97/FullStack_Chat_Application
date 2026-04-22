const ChatRepository = require('../../modules/chats/chat.repository');

// Debounce map: userId → timeout handle
const typingTimers = new Map();
const TYPING_TIMEOUT = 5000; // auto clear after 5s without stop event

/**
 * Socket events:
 *   typing       → broadcast to recipient
 *   stop_typing  → broadcast stop to recipient
 */
const typingHandler = (socket, io) => {
  const userId = socket.user._id.toString();

  const stopTyping = async (chatId) => {
    const key = `${userId}:${chatId}`;
    const timer = typingTimers.get(key);
    if (timer) {
      clearTimeout(timer);
      typingTimers.delete(key);
    }
    await _notifyRecipient(chatId, userId, io, 'stop_typing');
  };

  socket.on('typing', async ({ chatId }) => {
    if (!chatId) return;
    const key = `${userId}:${chatId}`;

    // Reset auto-stop timer
    if (typingTimers.has(key)) clearTimeout(typingTimers.get(key));
    typingTimers.set(
      key,
      setTimeout(() => stopTyping(chatId), TYPING_TIMEOUT)
    );

    await _notifyRecipient(chatId, userId, io, 'typing');
  });

  socket.on('stop_typing', async ({ chatId }) => {
    if (!chatId) return;
    await stopTyping(chatId);
  });

  socket.on('disconnect', () => {
    // Clean up all typing timers for this socket
    for (const [key] of typingTimers) {
      if (key.startsWith(`${userId}:`)) {
        clearTimeout(typingTimers.get(key));
        typingTimers.delete(key);
      }
    }
  });
};

async function _notifyRecipient(chatId, senderId, io, event) {
  try {
    const chat = await ChatRepository.findById(chatId);
    if (!chat) return;
    const recipient = chat.participants?.find(
      (p) => (p._id || p).toString() !== senderId
    );
    if (!recipient) return;
    io.to(`user:${(recipient._id || recipient).toString()}`).emit(event, {
      chatId,
      userId: senderId,
    });
  } catch (_) {
    // Non-critical — swallow
  }
}

module.exports = typingHandler;
