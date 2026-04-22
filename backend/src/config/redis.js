/**
 * In-memory presence store — replaces Redis for single-instance dev/staging.
 * Exports the same API so all callers (presence.handler, auth.service, etc.)
 * work without any changes.
 *
 * To re-enable Redis later, swap this file back and add the Redis adapter
 * in socket/index.js.
 */

// userId → { socketId, expiresAt }
const presenceMap = new Map();
const PRESENCE_TTL_MS = 30_000; // 30 seconds — heartbeat must refresh

// ─── Presence helpers ────────────────────────────────────────────────────────

const setUserOnline = async (userId, socketId) => {
  presenceMap.set(userId, {
    socketId,
    expiresAt: Date.now() + PRESENCE_TTL_MS,
  });
};

const setUserOffline = async (userId) => {
  presenceMap.delete(userId);
};

const getUserSocketId = async (userId) => {
  const entry = presenceMap.get(userId);
  if (!entry) return null;
  if (Date.now() > entry.expiresAt) {
    presenceMap.delete(userId);
    return null;
  }
  return entry.socketId;
};

const isUserOnline = async (userId) => {
  return (await getUserSocketId(userId)) !== null;
};

const refreshPresence = async (userId) => {
  const entry = presenceMap.get(userId);
  if (entry) {
    entry.expiresAt = Date.now() + PRESENCE_TTL_MS;
  }
};

// ─── Stubs for socket adapter (no-ops without Redis) ─────────────────────────
const getPubClient = () => null;
const getSubClient = () => null;
const getCacheClient = () => null;

module.exports = {
  getPubClient,
  getSubClient,
  getCacheClient,
  setUserOnline,
  setUserOffline,
  getUserSocketId,
  isUserOnline,
  refreshPresence,
};
