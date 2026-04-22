const admin = require('firebase-admin');
const config = require('./index');
const logger = require('../shared/utils/logger');

let initialized = false;

const initFirebase = () => {
  if (initialized) return;
  if (!config.firebase.projectId || !config.firebase.clientEmail || !config.firebase.privateKey) {
    logger.warn('Firebase credentials missing — FCM notifications disabled');
    return;
  }

  admin.initializeApp({
    credential: admin.credential.cert({
      projectId: config.firebase.projectId,
      clientEmail: config.firebase.clientEmail,
      privateKey: config.firebase.privateKey,
    }),
  });

  initialized = true;
  logger.info('Firebase Admin initialized');
};

const isFirebaseReady = () => initialized;

module.exports = { initFirebase, admin, isFirebaseReady };
