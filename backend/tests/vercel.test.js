process.env.DATA_STORE = 'memory';
process.env.NODE_ENV = 'test';

const { test } = require('node:test');
const assert = require('node:assert/strict');
const request = require('supertest');

test('Vercel entry exports a request handler that serves the API', async () => {
  const handler = require('../api/index');
  assert.equal(typeof handler, 'function');
  const res = await request(handler).get('/health');
  assert.equal(res.status, 200);
  const missing = await request(handler).get('/api/v1/nope');
  assert.equal(missing.status, 404);
});
