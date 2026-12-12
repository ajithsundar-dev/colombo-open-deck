const admin = require('firebase-admin');

let initialised = false;

/**
 * Initialises firebase-admin once. Credentials come from (in order):
 *  1. FIREBASE_SERVICE_ACCOUNT  - the whole service account JSON as one env var (used on Render)
 *  2. GOOGLE_APPLICATION_CREDENTIALS - a path to the JSON file (handy locally)
 */
function initFirebase() {
  if (initialised) return admin;

  const raw = process.env.FIREBASE_SERVICE_ACCOUNT;
  if (raw) {
    const serviceAccount = JSON.parse(raw);
    admin.initializeApp({ credential: admin.credential.cert(serviceAccount) });
  } else if (process.env.GOOGLE_APPLICATION_CREDENTIALS) {
    admin.initializeApp({ credential: admin.credential.applicationDefault() });
  } else {
    throw new Error(
      'Firebase credentials missing. Set FIREBASE_SERVICE_ACCOUNT or GOOGLE_APPLICATION_CREDENTIALS, ' +
        'or set DATA_STORE=memory for local testing.'
    );
  }

  initialised = true;
  return admin;
}

module.exports = { initFirebase };
