const { Server } = require('socket.io');
const { authenticateSocket } = require('../shared/middleware/auth.middleware');
const logger = require('../shared/utils/logger');
const presenceHandler = require('./handlers/presence.handler');
const messageHandler = require('./handlers/message.handler');
const typingHandler = require('./handlers/typing.handler');

/**
 * Bootstrap Socket.IO on top of an existing HTTP server.
 * @param {import('http').Server} httpServer
 * @param {string[]} allowedOrigins
 * @returns {import('socket.io').Server}
 */
const initSocketServer = (httpServer, allowedOrigins) => {
  const io = new Server(httpServer, {
    cors: {
      // Allow all origins in development; restrict in production
      origin: allowedOrigins.length ? allowedOrigins : '*',
      methods: ['GET', 'POST'],
      credentials: true,
    },
    pingTimeout: 20000,
    pingInterval: 25000,
    transports: ['websocket', 'polling'],
  });

  // ─── Auth middleware ─────────────────────────────────────────────────────
  io.use(authenticateSocket);

  // ─── Connection handler ──────────────────────────────────────────────────
  io.on('connection', async (socket) => {
    const user = socket.user;
    logger.info(`Socket connected: userId=${user._id} socketId=${socket.id}`);

    // Register presence + notify contacts
    await presenceHandler.onConnect(socket, io);

    // Register domain event handlers
    messageHandler(socket, io);
    typingHandler(socket, io);

    // ─── Disconnect ────────────────────────────────────────────────────────
    socket.on('disconnect', async (reason) => {
      logger.info(`Socket disconnected: userId=${user._id} reason=${reason}`);
      await presenceHandler.onDisconnect(socket, io);
    });

    // ─── Heartbeat presence refresh ───────────────────────────────────────
    socket.on('heartbeat', async () => {
      const { refreshPresence } = require('../config/redis');
      await refreshPresence(user._id.toString());
      socket.emit('heartbeat_ack');
    });

    // ─── Error boundary ───────────────────────────────────────────────────
    socket.on('error', (err) => {
      logger.error(`Socket error for userId=${user._id}:`, err);
    });
  });

  return io;
};

module.exports = initSocketServer;
