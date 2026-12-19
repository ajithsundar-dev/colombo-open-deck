const { test, afterEach } = require('node:test');
const assert = require('node:assert/strict');
const { readServiceAccount } = require('../src/config/firebase');

const sample = {
  type: 'service_account',
  project_id: 'p',
  client_email: 'a@p.iam.gserviceaccount.com',
  private_key: '-----BEGIN PRIVATE KEY-----\nabc\n-----END PRIVATE KEY-----\n',
};

afterEach(() => delete process.env.FIREBASE_SERVICE_ACCOUNT);

test('reads raw JSON service account', () => {
  process.env.FIREBASE_SERVICE_ACCOUNT = JSON.stringify(sample, null, 2);
  const r = readServiceAccount();
  assert.equal(r.status, 'ok');
  assert.equal(r.account.project_id, 'p');
});

test('reads base64 JSON and repairs escaped newlines in the key', () => {
  const broken = { ...sample, private_key: sample.private_key.replace(/\n/g, '\\n') };
  process.env.FIREBASE_SERVICE_ACCOUNT = Buffer.from(JSON.stringify(broken)).toString('base64');
  const r = readServiceAccount();
  assert.equal(r.status, 'ok');
  assert.ok(r.account.private_key.includes('\nabc\n'));
});

test('reports missing and invalid values without throwing', () => {
  assert.equal(readServiceAccount().status, 'missing');
  process.env.FIREBASE_SERVICE_ACCOUNT = '{"project_id": "p"';
  assert.equal(readServiceAccount().status, 'invalid');
  process.env.FIREBASE_SERVICE_ACCOUNT = '{"project_id": "p"}';
  assert.match(readServiceAccount().reason, /client_email/);
});
