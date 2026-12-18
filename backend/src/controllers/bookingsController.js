/**
 * @file    Bookings CRUD with seat-clash, date and deck rules.
 * Layer:   Controller
 */

const crypto = require('crypto');
const repos = require('../repositories');
const ApiError = require('../utils/ApiError');
const { validate } = require('../validators/validate');
const { bookingSchema, DAYS } = require('../validators/schemas');
const { takenSeats } = require('./schedulesController');

/** Today's date in Colombo (UTC+5:30) as YYYY-MM-DD. */
function colomboToday() {
  return new Date(Date.now() + 5.5 * 60 * 60 * 1000).toISOString().slice(0, 10);
}

function dayOfWeek(date) {
  // getUTCDay: 0 = Sunday
  return DAYS[(new Date(`${date}T00:00:00Z`).getUTCDay() + 6) % 7];
}

function newTicketCode() {
  return `COD-${crypto.randomBytes(4).toString('hex').toUpperCase()}`;
}

async function loadOwnBooking(req) {
  const booking = await repos.bookings.get(req.params.id);
  if (!booking) throw ApiError.notFound('Booking');
  if (booking.userId !== req.user.uid && !req.user.admin) throw ApiError.notFound('Booking');
  return booking;
}

/**
 * Checks a complete booking (after merging an update) against the timetable and other bookings.
 * Returns the derived fields (route info, fare, departure time).
 */
async function checkBooking(b, excludeBookingId) {
  const schedule = await repos.schedules.get(b.scheduleId);
  if (!schedule) throw ApiError.validation({ scheduleId: 'Unknown departure' });
  const route = await repos.routes.get(schedule.routeId);
  if (!route) throw ApiError.validation({ scheduleId: 'This departure no longer has a route' });

  const errors = {};
  if (b.travelDate < colomboToday()) errors.travelDate = 'travelDate cannot be in the past';
  else if (!schedule.days.includes(dayOfWeek(b.travelDate))) {
    errors.travelDate = `This departure does not run on ${dayOfWeek(b.travelDate)}`;
  }
  if (b.seats.length !== b.passengers) errors.seats = 'Pick one seat per passenger';

  const prefix = b.deck === 'upper' ? 'U' : 'L';
  const capacity = b.deck === 'upper' ? schedule.upperSeats : schedule.lowerSeats;
  const wrong = b.seats.filter((s) => s[0] !== prefix || Number(s.slice(1)) < 1 || Number(s.slice(1)) > capacity);
  if (wrong.length) errors.seats = `Seats not on the ${b.deck} deck: ${wrong.join(', ')}`;
  if (new Set(b.seats).size !== b.seats.length) errors.seats = 'The same seat was picked twice';
  if (Object.keys(errors).length) throw ApiError.validation(errors);

  const taken = new Set(await takenSeats(b.scheduleId, b.travelDate, excludeBookingId));
  const clash = b.seats.filter((s) => taken.has(s));
  if (clash.length) throw ApiError.conflict(`Seats already booked: ${clash.join(', ')}`, { takenSeats: clash });

  const unitFare = b.deck === 'upper' ? route.fareUpper : route.fareLower;
  return {
    routeId: route.id,
    routeName: route.name,
    routeCode: route.code,
    departureTime: schedule.departureTime,
    busNumber: schedule.busNumber,
    unitFare,
    totalFare: unitFare * b.passengers,
  };
}

/** GET /bookings - the signed-in user's bookings (admins: ?all=true for everyone's). */
async function list(req, res) {
  const filters = req.user.admin && req.query.all === 'true' ? {} : { userId: req.user.uid };
  const bookings = await repos.bookings.list(filters, 'travelDate');
  res.json({ data: bookings, count: bookings.length });
}

/** GET /bookings/:id - one of the user's bookings. */
async function get(req, res) {
  res.json({ data: await loadOwnBooking(req) });
}

/** POST /bookings - validates, checks seats and issues a ticket code (201). */
async function create(req, res) {
  const data = validate(bookingSchema, req.body);

  // A queued offline booking may be sent twice; clientRef makes the retry safe.
  if (data.clientRef) {
    const [existing] = await repos.bookings.list({ userId: req.user.uid, clientRef: data.clientRef });
    if (existing) return res.status(200).json({ data: existing, duplicate: true });
  }

  const derived = await checkBooking(data);
  const now = new Date().toISOString();
  const booking = await repos.bookings.create({
    ...data,
    ...derived,
    userId: req.user.uid,
    userEmail: req.user.email,
    ticketCode: newTicketCode(),
    status: 'confirmed',
    createdAt: now,
    updatedAt: now,
  });
  return res.status(201).json({ data: booking });
}

/** PUT /bookings/:id - changes date, departure, deck, seats or contact, re-checking seats. */
async function update(req, res) {
  const existing = await loadOwnBooking(req);
  const changes = validate(bookingSchema, req.body, { partial: true });
  delete changes.clientRef;
  const merged = { ...existing, ...changes };
  const derived = await checkBooking(merged, existing.id);
  const booking = await repos.bookings.update(existing.id, {
    ...changes,
    ...derived,
    updatedAt: new Date().toISOString(),
  });
  res.json({ data: booking });
}

/** DELETE /bookings/:id - cancels the booking and frees its seats (204). */
async function remove(req, res) {
  const existing = await loadOwnBooking(req);
  await repos.bookings.delete(existing.id);
  res.status(204).end();
}

module.exports = { list, get, create, update, remove, colomboToday, dayOfWeek };
