/**
 * @file    Creates the Express app: security middleware, /health, /api/v1 and error handling.
 * Layer:   App setup
 */

const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const morgan = require('morgan');

const { notFound, errorHandler } = require('./middleware/errorHandler');
const api = require('./routes');
const { credentialStatus } = require('./config/firebase');

function createApp() {
  const app = express();

  app.use(helmet());
  app.use(cors());
  app.use(express.json({ limit: '100kb' }));
  if (process.env.NODE_ENV !== 'test') app.use(morgan('dev'));

  app.get('/health', (req, res) => {
    res.json({
      status: 'ok',
      service: 'colombo-open-deck-api',
      time: new Date().toISOString(),
      // Helps diagnose hosting set-up; reports only whether credentials parse, never their values.
      firebaseCredentials: credentialStatus(),
    });
  });

  app.use('/api/v1', api);

  app.use(notFound);
  app.use(errorHandler);
  return app;
}

module.exports = createApp;
