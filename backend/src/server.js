require('dotenv').config();
const http = require('http');
const createApp = require('./app');
const { connectDB } = require('./config/database');
const { initFirebase } = require('./config/firebase');
const initSocketServer = require('./socket');
const config = require('./config');
const logger = require('./shared/utils/logger');

const start = async () => {
  try {
    // ─── Initialise dependencies ──────────────────────────────────────────
    await connectDB();
    initFirebase();

    // ─── Build HTTP server ────────────────────────────────────────────────
    const app = createApp();
    const httpServer = http.createServer(app);

    // ─── Attach Socket.IO ─────────────────────────────────────────────────
    initSocketServer(httpServer, config.allowedOrigins);

    // ─── Start listening ──────────────────────────────────────────────────
    httpServer.listen(config.port, () => {
      logger.info(`Server running on port ${config.port} [${config.env}]`);
    });

    // ─── Graceful shutdown ────────────────────────────────────────────────
    const gracefulShutdown = async (signal) => {
      logger.info(`${signal} received — shutting down gracefully...`);
      httpServer.close(async () => {
        const { disconnectDB } = require('./config/database');
        await disconnectDB();
        logger.info('All connections closed. Exiting.');
        process.exit(0);
      });

      // Force exit after 15 seconds
      setTimeout(() => {
        logger.error('Forced shutdown after timeout');
        process.exit(1);
      }, 15000);
    };

    process.on('SIGTERM', () => gracefulShutdown('SIGTERM'));
    process.on('SIGINT', () => gracefulShutdown('SIGINT'));

    process.on('unhandledRejection', (reason, promise) => {
      logger.error('Unhandled Rejection:', { reason, promise });
    });

    process.on('uncaughtException', (err) => {
      logger.error('Uncaught Exception:', err);
      process.exit(1);
    });
  } catch (error) {
    logger.error('Failed to start server:', error);
    process.exit(1);
  }
};

start();
