const express = require('express');
const router = express.Router();
const pollingWorker = require('../services/polling_worker');

// POST /test/trigger-deposit/:session_id
router.post('/trigger-deposit/:id', (req, res) => {
  const success = pollingWorker.triggerDeposit(req.params.id);
  if (success) {
    res.json({ message: 'Deposit triggered successfully!' });
  } else {
    res.status(400).json({ error: 'Session not found or not in WAITING state.' });
  }
});

module.exports = router;
