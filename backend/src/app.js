const express = require('express');
const helmet = require('helmet');
const cors = require('cors');
const compression = require('compression');
const morgan = require('morgan');

const config = require('./config');
const logger = require('./shared/utils/logger');
const errorHandler = require('./shared/middleware/errorHandler');
const { defaultLimiter } = require('./shared/middleware/rateLimiter');
const { AppError } = require('./shared/utils/errors');

// ─── Route imports ────────────────────────────────────────────────────────────
const authRoutes = require('./modules/auth/auth.routes');
const userRoutes = require('./modules/users/user.routes');
const chatRoutes = require('./modules/chats/chat.routes');
const deviceRoutes = require('./modules/devices/device.routes');

const createApp = () => {
  const app = express();

  // ─── Security ──────────────────────────────────────────────────────────────
  app.use(helmet());
  app.use(
    cors({
      origin: (origin, cb) => {
        // Allow requests with no origin (mobile apps, curl, Postman)
        // and any origin in development mode
        if (!origin || config.env === 'development' || config.allowedOrigins.includes(origin)) {
          return cb(null, true);
        }
        cb(new Error(`CORS blocked: ${origin}`));
      },
      credentials: true,
    })
  );

  // ─── Performance ───────────────────────────────────────────────────────────
  app.use(compression());

  // ─── Body parsing ──────────────────────────────────────────────────────────
  app.use(express.json({ limit: '2mb' }));
  app.use(express.urlencoded({ extended: true, limit: '2mb' }));

  // ─── Logging ───────────────────────────────────────────────────────────────
  if (config.env !== 'test') {
    app.use(
      morgan('combined', {
        stream: { write: (msg) => logger.http(msg.trim()) },
      })
    );
  }

  // ─── Global rate limiter ───────────────────────────────────────────────────
  app.use(defaultLimiter);

  // ─── Health check ──────────────────────────────────────────────────────────
  app.get('/health', (req, res) => {
    res.json({
      status: 'ok',
      uptime: process.uptime(),
      timestamp: new Date().toISOString(),
      env: config.env,
    });
  });

  // ─── API routes ────────────────────────────────────────────────────────────
  app.use('/api/v1/auth', authRoutes);
  app.use('/api/v1/users', userRoutes);
  app.use('/api/v1/chats', chatRoutes);
  app.use('/api/v1/devices', deviceRoutes);

  // ─── 404 handler ───────────────────────────────────────────────────────────
  app.use((req, res, next) => {
    next(new AppError(`Route ${req.method} ${req.originalUrl} not found`, 404, 'NOT_FOUND'));
  });

  // ─── Global error handler ─────────────────────────────────────────────────
  app.use(errorHandler);

  return app;
};

module.exports = createApp;
