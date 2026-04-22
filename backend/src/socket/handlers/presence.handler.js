const {
  setUserOnline,
  setUserOffline,
  isUserOnline,
} = require('../../config/redis');
const UserRepository = require('../../modules/users/user.repository');
const ChatRepository = require('../../modules/chats/chat.repository');
const logger = require('../../shared/utils/logger');

const presenceHandler = {
  async onConnect(socket, io) {
    const userId = socket.user._id.toString();

    // Store userId → socketId in Redis
    await setUserOnline(userId, socket.id);

    // Mark user online in MongoDB (best-effort, non-blocking)
    UserRepository.setOnlineStatus(userId, true).catch((err) =>
      logger.error('setOnlineStatus error:', err)
    );

    // Join personal room for direct targeting
    socket.join(`user:${userId}`);

    // Notify chat partners that this user is online
    await _notifyContacts(userId, io, { event: 'user:online', data: { userId } });

    // Emit list of online contacts to the connecting user
    const onlineContacts = await _getOnlineContacts(userId);
    socket.emit('contacts:online', { onlineUsers: onlineContacts });
  },

  async onDisconnect(socket, io) {
    const userId = socket.user._id.toString();

    // Small delay to handle page refresh reconnects gracefully
    setTimeout(async () => {
      const stillOnline = await isUserOnline(userId);
      if (!stillOnline) return; // reconnected on another socket

      await setUserOffline(userId);
      const lastSeen = new Date();

      UserRepository.setOnlineStatus(userId, false).catch((err) =>
        logger.error('setOnlineStatus(offline) error:', err)
      );

      await _notifyContacts(userId, io, {
        event: 'user:offline',
        data: { userId, lastSeen },
      });
    }, 3000);
  },
};

// ─── Helpers ──────────────────────────────────────────────────────────────────

async function _getContactUserIds(userId) {
  const chats = await ChatRepository.findByUserId(userId, 200);
  const ids = new Set();
  for (const chat of chats) {
    for (const p of chat.participants) {
      const pid = p._id ? p._id.toString() : p.toString();
      if (pid !== userId) ids.add(pid);
    }
  }
  return [...ids];
}

async function _getOnlineContacts(userId) {
  const contactIds = await _getContactUserIds(userId);
  const results = await Promise.all(
    contactIds.map(async (id) => ({ id, online: await isUserOnline(id) }))
  );
  return results.filter((r) => r.online).map((r) => r.id);
}

async function _notifyContacts(userId, io, { event, data }) {
  const contactIds = await _getContactUserIds(userId);
  for (const contactId of contactIds) {
    io.to(`user:${contactId}`).emit(event, data);
  }
}

module.exports = presenceHandler;
