const { admin, isFirebaseReady } = require('../../config/firebase');
const DeviceRepository = require('../devices/device.repository');
const logger = require('../../shared/utils/logger');

class NotificationService {
  /**
   * Send a push notification to all active devices of a user.
   * Silently skips if FCM is not configured or user has no devices.
   */
  async sendToUser(recipientId, { title, body, data = {} }) {
    if (!isFirebaseReady()) return;

    const devices = await DeviceRepository.getActiveTokensByUserId(recipientId);
    if (!devices.length) return;

    const tokens = devices.map((d) => d.fcmToken);

    const message = {
      notification: { title, body },
      data: Object.fromEntries(
        Object.entries(data).map(([k, v]) => [k, String(v)])
      ),
      android: {
        priority: 'high',
        notification: { sound: 'default', channelId: 'chat_messages' },
      },
      apns: {
        payload: { aps: { sound: 'default', badge: 1 } },
        headers: { 'apns-priority': '10' },
      },
    };

    try {
      const response = await admin.messaging().sendEachForMulticast({
        tokens,
        ...message,
      });

      // Deactivate invalid tokens
      response.responses.forEach(async (resp, idx) => {
        if (
          !resp.success &&
          (resp.error?.code === 'messaging/registration-token-not-registered' ||
            resp.error?.code === 'messaging/invalid-registration-token')
        ) {
          logger.warn(`Deactivating stale FCM token: ${tokens[idx]}`);
          await DeviceRepository.deactivateByToken(tokens[idx]);
        }
      });

      logger.info(
        `FCM sent to ${recipientId}: ${response.successCount}/${tokens.length} delivered`
      );
    } catch (err) {
      logger.error('FCM send error:', err);
    }
  }

  async sendNewMessageNotification(recipientId, { senderName, messagePreview, chatId, senderId }) {
    return this.sendToUser(recipientId, {
      title: senderName,
      body: messagePreview.length > 100 ? `${messagePreview.slice(0, 97)}...` : messagePreview,
      data: {
        type: 'new_message',
        chatId: chatId.toString(),
        senderId: senderId.toString(),
      },
    });
  }
}

module.exports = new NotificationService();
