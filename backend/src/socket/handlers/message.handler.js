const MessageService = require('../../modules/messages/message.service');
const ChatRepository = require('../../modules/chats/chat.repository');
const NotificationService = require('../../modules/notifications/notification.service');
const UserRepository = require('../../modules/users/user.repository');
const logger = require('../../shared/utils/logger');

/**
 * Socket events handled:
 *   send_message   → persist + relay
 *   message_delivered → update status + ack sender
 *   message_seen   → bulk mark seen + ack sender
 */
const messageHandler = (socket, io) => {
  const userId = socket.user._id.toString();

  // ─── send_message ──────────────────────────────────────────────────────────
  socket.on('send_message', async (payload, ack) => {
    const { chatId, content, type = 'text', clientMessageId } = payload || {};

    if (!chatId || !content) {
      return ack?.({ success: false, error: 'chatId and content are required' });
    }

    try {
      const { message, isDuplicate } = await MessageService.sendMessage({
        chatId,
        senderId: userId,
        content,
        type,
        clientMessageId,
      });

      // ACK to sender with server message id
      ack?.({ success: true, message, isDuplicate });

      if (isDuplicate) return;

      // Relay to recipient's room
      const chat = await ChatRepository.findById(chatId);
      const recipient = chat?.participants?.find(
        (p) => (p._id || p).toString() !== userId
      );

      if (recipient) {
        const recipientId = (recipient._id || recipient).toString();
        io.to(`user:${recipientId}`).emit('receive_message', { message });

        // Auto-send delivered ack if recipient is in this chat room
        const recipientSockets = await io.in(`user:${recipientId}`).fetchSockets();
        if (recipientSockets.length > 0) {
          // Recipient is connected — emit delivered
          socket.emit('message_status_update', {
            messageId: message._id,
            chatId,
            status: 'delivered',
          });
          await MessageService.markDelivered(chatId, recipientId);
        }

        // Always send FCM push so the notification arrives in foreground
        // AND background. The mobile app suppresses it when already in this chat.
        try {
          const sender = await UserRepository.findById(userId);
          const preview = content.length > 100 ? `${content.slice(0, 97)}...` : content;
          await NotificationService.sendNewMessageNotification(recipientId, {
            senderName: sender?.name ?? 'New message',
            messagePreview: preview,
            chatId,
            senderId: userId,
          });
        } catch (notifErr) {
          logger.warn('Push notification failed:', notifErr.message);
        }
      }
    } catch (err) {
      logger.error('send_message error:', err);
      ack?.({ success: false, error: err.message });
    }
  });

  // ─── message_delivered ─────────────────────────────────────────────────────
  socket.on('message_delivered', async ({ chatId }, ack) => {
    if (!chatId) return ack?.({ success: false, error: 'chatId required' });

    try {
      await MessageService.markDelivered(chatId, userId);

      // Notify the sender(s) in this chat of delivered status
      const chat = await ChatRepository.findById(chatId);
      const sender = chat?.participants?.find(
        (p) => (p._id || p).toString() !== userId
      );
      if (sender) {
        io.to(`user:${(sender._id || sender).toString()}`).emit('message_status_update', {
          chatId,
          status: 'delivered',
          byUserId: userId,
        });
      }
      ack?.({ success: true });
    } catch (err) {
      logger.error('message_delivered error:', err);
      ack?.({ success: false, error: err.message });
    }
  });

  // ─── message_seen ──────────────────────────────────────────────────────────
  socket.on('message_seen', async ({ chatId }, ack) => {
    if (!chatId) return ack?.({ success: false, error: 'chatId required' });

    try {
      await MessageService.markSeen(chatId, userId);

      const chat = await ChatRepository.findById(chatId);
      const sender = chat?.participants?.find(
        (p) => (p._id || p).toString() !== userId
      );
      if (sender) {
        io.to(`user:${(sender._id || sender).toString()}`).emit('message_status_update', {
          chatId,
          status: 'seen',
          byUserId: userId,
        });
      }
      ack?.({ success: true });
    } catch (err) {
      logger.error('message_seen error:', err);
      ack?.({ success: false, error: err.message });
    }
  });
};

module.exports = messageHandler;
