const express = require('express');
const { authenticate } = require('../../shared/middleware/auth.middleware');
const { registerDevice } = require('./device.controller');

const router = express.Router();

// POST /api/v1/devices/register
router.post('/register', authenticate, registerDevice);

module.exports = router;
