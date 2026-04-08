const sessionStore = require('../models/session_store');

let isRunning = false;

function start() {
  if (isRunning) return;
  isRunning = true;
  console.log('[Worker] Backend polling worker started.');

  setInterval(() => {
    const sessions = sessionStore.getAll().filter(s => s.status === 'WAITING');
    
    if (sessions.length === 0) return;

    // Simulation: check for transactions
    // For MVP, we only recommend one active session.
    // In this mock, we just look at the first waiting session.
    
    // We'll simulate a deposit detection based on a "mock_deposit.json" file
    // Or just a simple timer for demonstration.
    
    sessions.forEach(session => {
        // If we want to simulate a deposit, we could check a file or an external flag.
        // For now, let's just log that we are polling.
        // console.log(`[Worker] Polling for session: ${session.session_id}`);
    });

  }, 2000);
}

// Helper to manually trigger a deposit for a session (for testing)
function triggerDeposit(sessionId) {
  const session = sessionStore.get(sessionId);
  if (session && session.status === 'WAITING') {
    session.status = 'PAID';
    session.paid_at = new Date().toISOString();
    sessionStore.set(sessionId, session);
    console.log(`[Worker] New deposit detected! Session ${sessionId} marked as PAID.`);
    return true;
  }
  return false;
}

module.exports = {
  start,
  triggerDeposit
};
