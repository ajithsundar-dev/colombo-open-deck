/**
 * @file    Starts the HTTP server on PORT for local development.
 * Layer:   Entry point (local)
 */

require('dotenv').config();
const createApp = require('./app');

const port = process.env.PORT || 3000;

async function start() {
  if (process.env.DATA_STORE === 'memory') {
    // No Firebase needed: load the demo data into memory so the API is usable straight away.
    const seedAll = require('../seed/seed');
    console.log('DATA_STORE=memory, seeded', await seedAll());
  }
  createApp().listen(port, () => {
    console.log(`Colombo Open Deck API listening on port ${port}`);
  });
}

start();
