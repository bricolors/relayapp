const express = require('express');
const cors = require('cors');
const bodyParser = require('body-parser');
const sessionRoutes = require('./routes/sessions');
const testRoutes = require('./routes/test');
const pollingWorker = require('./services/polling_worker');

const app = express();
const PORT = process.env.PORT || 3000;

app.use(cors());
app.use(bodyParser.json());

// Routes
app.use('/payment-sessions', sessionRoutes);
app.use('/test', testRoutes);


// Start polling worker (mock)
pollingWorker.start();

app.listen(PORT, '0.0.0.0', () => {
  console.log(`Server is running on http://0.0.0.0:${PORT}`);
});
