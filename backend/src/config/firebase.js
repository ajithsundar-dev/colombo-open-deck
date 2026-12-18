/**
 * @file    Initialises firebase-admin from the service-account credentials.
 * Layer:   Config
 */

const admin = require('firebase-admin');

let initialised = false;

/**
 * Reads the service account from FIREBASE_SERVICE_ACCOUNT. Accepts the raw JSON file contents
 * or the same JSON base64-encoded, and repairs a private key whose newlines arrived as "\\n"
 * (a common copy-paste problem in hosting dashboards).
 * Returns { status: 'missing' | 'invalid' | 'ok', account?, reason? } without throwing.
 */
function readServiceAccount() {
  const raw = (process.env.FIREBASE_SERVICE_ACCOUNT || '').trim();
  if (!raw) return { status: 'missing' };

  let text = raw;
  if (!text.startsWith('{')) {
    try {
      text = Buffer.from(text, 'base64').toString('utf8').trim();
    } catch {
      // fall through to the JSON error below
    }
  }

  let account;
  try {
    account = JSON.parse(text);
  } catch (err) {
    return { status: 'invalid', reason: `not valid JSON (${err.message})` };
  }

  for (const field of ['project_id', 'client_email', 'private_key']) {
    if (!account[field]) return { status: 'invalid', reason: `missing "${field}"` };
  }
  account.private_key = account.private_key.replace(/\\n/g, '\n');
  return { status: 'ok', account };
}

/** Which credentials are configured, for /health. Never includes secret values. */
function credentialStatus() {
  if (process.env.DATA_STORE === 'memory') return 'memory';
  const fromEnv = readServiceAccount();
  if (fromEnv.status !== 'missing') return fromEnv.status === 'ok' ? 'ok' : `invalid: ${fromEnv.reason}`;
  return process.env.GOOGLE_APPLICATION_CREDENTIALS ? 'file' : 'missing';
}

/**
 * Initialises firebase-admin once. Credentials come from (in order):
 *  1. FIREBASE_SERVICE_ACCOUNT - the whole service account JSON (used on Vercel/Render)
 *  2. GOOGLE_APPLICATION_CREDENTIALS - a path to the JSON file (handy locally)
 */
function initFirebase() {
  if (initialised) return admin;

  const fromEnv = readServiceAccount();
  if (fromEnv.status === 'ok') {
    admin.initializeApp({ credential: admin.credential.cert(fromEnv.account) });
  } else if (fromEnv.status === 'invalid') {
    throw new Error(`FIREBASE_SERVICE_ACCOUNT is ${fromEnv.reason}. Paste the whole serviceAccountKey.json contents.`);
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

module.exports = { initFirebase, readServiceAccount, credentialStatus };
