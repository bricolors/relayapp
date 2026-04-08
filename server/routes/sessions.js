const express = require('express');
const router = express.Router();
const { v4: uuidv4 } = require('uuid');
const sessionStore = require('../models/session_store');

// POST /payment-sessions
router.post('/', (req, res) => {
  const { client_device_id } = req.body;
  const sessionId = `sess_${uuidv4().substring(0, 8)}`;
  
  const newSession = {
    session_id: sessionId,
    status: 'WAITING',
    account_id: 'dedicated_account_01',
    started_at: new Date().toISOString(),
    paid_at: null,
    expires_in_sec: 180, // 3 minutes
    client_device_id: client_device_id || 'unknown_tablet',
    qr_value: 'https://payment-qr.example.com/pay?acc=dedicated_01'
  };
  
  sessionStore.set(sessionId, newSession);
  console.log(`[Session Created] ${sessionId} for ${newSession.client_device_id}`);
  
  res.status(201).json(newSession);
});

// GET /payment-sessions/:id
router.get('/:id', (req, res) => {
  const session = sessionStore.get(req.params.id);
  
  if (!session) {
    return res.status(404).json({ error: 'Session not found' });
  }
  
  // Calculate remaining time
  const now = new Date();
  const startedAt = new Date(session.started_at);
  const elapsedSec = Math.floor((now - startedAt) / 1000);
  const remainingSec = Math.max(0, session.expires_in_sec - elapsedSec);
  
  if (remainingSec === 0 && session.status === 'WAITING') {
    session.status = 'EXPIRED';
    sessionStore.set(session.session_id, session);
  }
  
  res.json({
    session_id: session.session_id,
    status: session.status,
    paid_at: session.paid_at,
    expires_in_sec: remainingSec
  });
});

// POST /payment-sessions/:id/notify-paid
// Called by the tablet when it detects a deposit notification
router.post('/:id/notify-paid', (req, res) => {
  const { id } = req.params;
  const { notification_title, notification_text, notification_timestamp } = req.body;
  
  const session = sessionStore.get(id);
  if (!session) {
    return res.status(404).json({ error: 'Session not found' });
  }
  
  if (session.status !== 'WAITING') {
    return res.status(400).json({ 
      error: `Cannot notify-paid for session in status: ${session.status}` 
    });
  }
  
  // Update session status
  session.status = 'PAID';
  session.paid_at = new Date().toISOString();
  session.notification_info = {
    title: notification_title,
    text: notification_text,
    timestamp: notification_timestamp
  };
  
  sessionStore.set(id, session);
  
  console.log(`[Deposit Confirmed via Notification] Session: ${id}`);
  console.log(` > Title: ${notification_title}`);
  console.log(` > Text: ${notification_text}`);
  
  res.json({ success: true, status: 'PAID' });
});

// POST /notifications/external
// Called by an external device (phone) to report a notification
router.post('/external-report', (req, res) => {
  const { notification_title, notification_text, notification_timestamp } = req.body;
  
  console.log(`[External Notification Received]`);
  console.log(` > Title: ${notification_title}`);
  console.log(` > Text: ${notification_text}`);

  // Find the most recent WAITING session
  const sessions = sessionStore.getAll();
  const waitingSessions = sessions
    .filter(s => s.status === 'WAITING')
    .sort((a, b) => new Date(b.started_at) - new Date(a.started_at));

  if (waitingSessions.length === 0) {
    console.log(' > No waiting sessions found to match.');
    return res.status(200).json({ success: false, message: 'No waiting sessions found' });
  }

  // Match with the most recent session
  const targetSession = waitingSessions[0];
  targetSession.status = 'PAID';
  targetSession.paid_at = new Date().toISOString();
  targetSession.notification_info = {
    title: notification_title,
    text: notification_text,
    timestamp: notification_timestamp,
    source: 'external_device'
  };

  sessionStore.set(targetSession.session_id, targetSession);
  console.log(` > Session ${targetSession.session_id} matched and marked as PAID.`);

  res.json({ success: true, matched_session_id: targetSession.session_id });
});

module.exports = router;
