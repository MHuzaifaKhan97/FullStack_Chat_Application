const jwt = require('jsonwebtoken');
const config = require('../../config');
const { UnauthorizedError } = require('../utils/errors');
const UserRepository = require('../../modules/users/user.repository');

/**
 * Verifies the JWT access token from Authorization header.
 * Attaches req.user = { _id, email, name, ... }
 */
const authenticate = async (req, res, next) => {
  try {
    const authHeader = req.headers.authorization;
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      throw new UnauthorizedError('No token provided');
    }

    const token = authHeader.split(' ')[1];
    const decoded = jwt.verify(token, config.jwt.accessSecret);

    const user = await UserRepository.findById(decoded.userId);
    if (!user) throw new UnauthorizedError('User no longer exists');

    req.user = user;
    next();
  } catch (err) {
    next(err);
  }
};

/**
 * Socket.IO authentication middleware — validates token in handshake.
 */
const authenticateSocket = async (socket, next) => {
  try {
    const token =
      socket.handshake.auth?.token ||
      socket.handshake.headers?.authorization?.split(' ')[1];

    if (!token) return next(new UnauthorizedError('No token provided'));

    const decoded = jwt.verify(token, config.jwt.accessSecret);
    const user = await UserRepository.findById(decoded.userId);
    if (!user) return next(new UnauthorizedError('User not found'));

    socket.user = user;
    next();
  } catch (err) {
    next(new UnauthorizedError('Invalid token'));
  }
};

module.exports = { authenticate, authenticateSocket };
