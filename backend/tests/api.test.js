process.env.DATA_STORE = 'memory';
process.env.ALLOW_TEST_TOKENS = 'true';
process.env.NODE_ENV = 'test';

const { test, before, beforeEach } = require('node:test');
const assert = require('node:assert/strict');
const request = require('supertest');

const createApp = require('../src/app');
const repos = require('../src/repositories');
const seedAll = require('../seed/seed');
const { colomboToday, dayOfWeek } = require('../src/controllers/bookingsController');

const app = createApp();
const USER = { Authorization: 'Bearer test-alice' };
const OTHER = { Authorization: 'Bearer test-bob' };
const ADMIN = { Authorization: 'Bearer test-admin-ops' };

function futureDate(days = 3) {
  const d = new Date(`${colomboToday()}T00:00:00Z`);
  d.setUTCDate(d.getUTCDate() + days);
  return d.toISOString().slice(0, 10);
}

function bookingBody(overrides = {}) {
  return {
    scheduleId: 'hl-0830',
    travelDate: futureDate(),
    deck: 'upper',
    passengers: 2,
    seats: ['U1', 'U2'],
    contactName: 'Alice Perera',
    contactPhone: '+94771234567',
    ...overrides,
  };
}

before(async () => {});
beforeEach(async () => {
  Object.values(repos).forEach((r) => r.clear());
  await seedAll();
});

test('health check responds', async () => {
  const res = await request(app).get('/health');
  assert.equal(res.status, 200);
  assert.equal(res.body.status, 'ok');
});

test('lists routes and searches by stop name', async () => {
  const all = await request(app).get('/api/v1/routes');
  assert.equal(all.body.count, 3);
  const res = await request(app).get('/api/v1/routes?search=gangaramaya');
  assert.deepEqual(
    res.body.data.map((r) => r.id),
    ['city-temples']
  );
});

test('route detail includes ordered stops and departures', async () => {
  const res = await request(app).get('/api/v1/routes/heritage-loop');
  assert.equal(res.status, 200);
  assert.equal(res.body.data.stops[0].id, 'fort-clock-tower');
  assert.equal(res.body.data.schedules.length, 4);
});

test('unknown resource returns 404 JSON', async () => {
  const res = await request(app).get('/api/v1/stops/nope');
  assert.equal(res.status, 404);
  assert.equal(res.body.error.code, 'NOT_FOUND');
});

test('admin endpoints reject normal users and accept admins', async () => {
  const body = {
    name: 'Beira Lake',
    category: 'park',
    story: 'A lake in the heart of the city.',
    lat: 6.92,
    lng: 79.85,
  };
  assert.equal((await request(app).post('/api/v1/stops').send(body)).status, 401);
  assert.equal((await request(app).post('/api/v1/stops').set(USER).send(body)).status, 403);
  const created = await request(app).post('/api/v1/stops').set(ADMIN).send(body);
  assert.equal(created.status, 201);
  const updated = await request(app).put(`/api/v1/stops/${created.body.data.id}`).set(ADMIN).send({ entryFee: 'Free' });
  assert.equal(updated.body.data.entryFee, 'Free');
  assert.equal((await request(app).delete(`/api/v1/stops/${created.body.data.id}`).set(ADMIN)).status, 204);
});

test('stop validation returns field errors', async () => {
  const res = await request(app).post('/api/v1/stops').set(ADMIN).send({ name: 'X', category: 'zoo' });
  assert.equal(res.status, 422);
  assert.ok(res.body.error.details.category);
  assert.ok(res.body.error.details.lat);
});

test('booking CRUD for the owner', async () => {
  const created = await request(app).post('/api/v1/bookings').set(USER).send(bookingBody());
  assert.equal(created.status, 201);
  const b = created.body.data;
  assert.match(b.ticketCode, /^COD-[0-9A-F]{8}$/);
  assert.equal(b.totalFare, 5000);

  const list = await request(app).get('/api/v1/bookings').set(USER);
  assert.equal(list.body.count, 1);

  const updated = await request(app)
    .put(`/api/v1/bookings/${b.id}`)
    .set(USER)
    .send({ deck: 'lower', seats: ['L3', 'L4'] });
  assert.equal(updated.status, 200);
  assert.equal(updated.body.data.totalFare, 3000);

  assert.equal((await request(app).delete(`/api/v1/bookings/${b.id}`).set(USER)).status, 204);
  assert.equal((await request(app).get(`/api/v1/bookings/${b.id}`).set(USER)).status, 404);
});

test('other users cannot see a booking', async () => {
  const created = await request(app).post('/api/v1/bookings').set(USER).send(bookingBody());
  const res = await request(app).get(`/api/v1/bookings/${created.body.data.id}`).set(OTHER);
  assert.equal(res.status, 404);
});

test('double booking a seat returns 409 and availability reflects it', async () => {
  await request(app).post('/api/v1/bookings').set(USER).send(bookingBody());
  const clash = await request(app)
    .post('/api/v1/bookings')
    .set(OTHER)
    .send(bookingBody({ passengers: 1, seats: ['U2'] }));
  assert.equal(clash.status, 409);
  const avail = await request(app).get(`/api/v1/schedules/hl-0830/availability?date=${futureDate()}`);
  assert.deepEqual(avail.body.data.takenSeats.sort(), ['U1', 'U2']);
  assert.equal(avail.body.data.upperAvailable, 28);
});

test('booking rules: past dates, seat count, deck and running days', async () => {
  const past = await request(app)
    .post('/api/v1/bookings')
    .set(USER)
    .send(bookingBody({ travelDate: '2020-01-01' }));
  assert.equal(past.status, 422);
  const count = await request(app)
    .post('/api/v1/bookings')
    .set(USER)
    .send(bookingBody({ seats: ['U1'] }));
  assert.equal(count.status, 422);
  const deck = await request(app)
    .post('/api/v1/bookings')
    .set(USER)
    .send(bookingBody({ seats: ['L1', 'L2'] }));
  assert.equal(deck.status, 422);

  // ss-1745 only runs Fri-Sun: find the next weekday
  let d = 1;
  while (['fri', 'sat', 'sun'].includes(dayOfWeek(futureDate(d)))) d += 1;
  const day = await request(app)
    .post('/api/v1/bookings')
    .set(USER)
    .send(bookingBody({ scheduleId: 'ss-1745', travelDate: futureDate(d) }));
  assert.equal(day.status, 422);
  assert.ok(day.body.error.details.travelDate);
});

test('replaying a queued booking with the same clientRef does not duplicate it', async () => {
  const body = bookingBody({ clientRef: 'offline-123' });
  const first = await request(app).post('/api/v1/bookings').set(USER).send(body);
  const second = await request(app).post('/api/v1/bookings').set(USER).send(body);
  assert.equal(first.status, 201);
  assert.equal(second.status, 200);
  assert.equal(second.body.data.id, first.body.data.id);
});

test('reviews CRUD, private notes and average rating', async () => {
  const pub = await request(app)
    .post('/api/v1/reviews')
    .set(USER)
    .send({ stopId: 'galle-face-green', rating: 5, title: 'Great sunset' });
  assert.equal(pub.status, 201);
  await request(app)
    .post('/api/v1/reviews')
    .set(USER)
    .send({ stopId: 'galle-face-green', rating: 2, title: 'My note', isPrivate: true });

  const asOther = await request(app).get('/api/v1/reviews?stopId=galle-face-green').set(OTHER);
  assert.equal(asOther.body.count, 1);
  assert.equal(asOther.body.averageRating, 5);

  const forbidden = await request(app).put(`/api/v1/reviews/${pub.body.data.id}`).set(OTHER).send({ rating: 1 });
  assert.equal(forbidden.status, 403);

  const edited = await request(app).put(`/api/v1/reviews/${pub.body.data.id}`).set(USER).send({ rating: 4 });
  assert.equal(edited.body.data.rating, 4);
  assert.equal((await request(app).delete(`/api/v1/reviews/${pub.body.data.id}`).set(USER)).status, 204);
});

test('invalid JSON body gives 400', async () => {
  const res = await request(app)
    .post('/api/v1/reviews')
    .set(USER)
    .set('Content-Type', 'application/json')
    .send('{bad json');
  assert.equal(res.status, 400);
});
