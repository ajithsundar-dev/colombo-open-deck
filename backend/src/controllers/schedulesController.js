/**
 * @file    Timetable CRUD and seat availability.
 * Layer:   Controller
 */

const repos = require('../repositories');
const ApiError = require('../utils/ApiError');
const crudController = require('./crudController');
const { scheduleSchema } = require('../validators/schemas');
const { DATE } = require('../validators/validate');

async function checkRouteExists(data) {
  if (data.routeId && !(await repos.routes.get(data.routeId))) {
    throw ApiError.validation({ routeId: 'Unknown route' });
  }
}

const base = crudController(repos.schedules, scheduleSchema, 'Schedule', {
  filterFields: ['routeId'],
  orderBy: 'departureTime',
  beforeSave: checkRouteExists,
});

/** Seats already taken on a departure for a date. */
async function takenSeats(scheduleId, travelDate, excludeBookingId) {
  const bookings = await repos.bookings.list({ scheduleId, travelDate });
  return bookings.filter((b) => b.id !== excludeBookingId).flatMap((b) => b.seats || []);
}

/** GET /schedules/:id/availability?date=YYYY-MM-DD */
async function availability(req, res) {
  const schedule = await repos.schedules.get(req.params.id);
  if (!schedule) throw ApiError.notFound('Schedule');
  const date = req.query.date;
  if (!date || !DATE.test(date)) throw ApiError.validation({ date: 'date query must be YYYY-MM-DD' });

  const taken = await takenSeats(schedule.id, date);
  res.json({
    data: {
      scheduleId: schedule.id,
      date,
      upperSeats: schedule.upperSeats,
      lowerSeats: schedule.lowerSeats,
      takenSeats: taken,
      upperAvailable: schedule.upperSeats - taken.filter((s) => s.startsWith('U')).length,
      lowerAvailable: schedule.lowerSeats - taken.filter((s) => s.startsWith('L')).length,
    },
  });
}

module.exports = { ...base, availability, takenSeats };
