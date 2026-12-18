/**
 * @file    Verifies the Firebase ID token and checks admin rights.
 * Layer:   Middleware
 */

const ApiError = require('../utils/ApiError');
const { initFirebase } = require('../config/firebase');

/**
 * Verifies the Firebase ID token sent as "Authorization: Bearer <token>"
 * and puts the decoded user on req.user ({ uid, email, name, admin }).
 *
 * For automated tests only, ALLOW_TEST_TOKENS=true accepts "test-<uid>" or "test-admin-<uid>".
 * This is never enabled in production.
 */
async function verifyToken(token) {
  if (process.env.ALLOW_TEST_TOKENS === 'true' && token.startsWith('test-')) {
    const isAdmin = token.startsWith('test-admin-');
    const uid = token.replace(/^test-(admin-)?/, '');
    return { uid, email: `${uid}@test.local`, name: uid, admin: isAdmin };
  }
  return initFirebase().auth().verifyIdToken(token);
}

function adminEmails() {
  return (process.env.ADMIN_EMAILS || '')
    .split(',')
    .map((e) => e.trim().toLowerCase())
    .filter(Boolean);
}

async function requireAuth(req, res, next) {
  const header = req.headers.authorization || '';
  const [scheme, token] = header.split(' ');
  if (scheme !== 'Bearer' || !token) {
    return next(ApiError.unauthorized('Missing "Authorization: Bearer <Firebase ID token>" header'));
  }

  try {
    const decoded = await verifyToken(token);
    const email = (decoded.email || '').toLowerCase();
    req.user = {
      uid: decoded.uid,
      email,
      name: decoded.name || email.split('@')[0] || 'Traveller',
      admin: decoded.admin === true || adminEmails().includes(email),
    };
    return next();
  } catch (err) {
    const expired = err.code === 'auth/id-token-expired';
    return next(ApiError.unauthorized(expired ? 'Session expired, please sign in again' : 'Invalid auth token'));
  }
}

function requireAdmin(req, res, next) {
  if (!req.user || !req.user.admin) return next(ApiError.forbidden('Admin access required'));
  return next();
}

module.exports = { requireAuth, requireAdmin };
