/**
 * @file    Serverless entry: exports the Express app for Vercel.
 * Layer:   Entry point (Vercel)
 */

/**
 * Vercel serverless entry point. Vercel calls the exported Express app for every request
 * (vercel.json rewrites all paths here). Locally and on other hosts, src/index.js is used instead.
 * Credentials come from the FIREBASE_SERVICE_ACCOUNT and ADMIN_EMAILS environment variables.
 */
const createApp = require('../src/app');

module.exports = createApp();
