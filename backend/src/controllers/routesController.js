/**
 * @file    Routes CRUD; route detail includes stops and departures.
 * Layer:   Controller
 */

const repos = require('../repositories');
const ApiError = require('../utils/ApiError');
const crudController = require('./crudController');
const { routeSchema } = require('../validators/schemas');

async function checkStopsExist(data) {
  if (!data.stopIds) return;
  const missing = [];
  for (const id of data.stopIds) {
    if (!(await repos.stops.get(id))) missing.push(id);
  }
  if (missing.length) throw ApiError.validation({ stopIds: `Unknown stop ids: ${missing.join(', ')}` });
}

const base = crudController(repos.routes, routeSchema, 'Route', {
  searchFields: ['name', 'code', 'description'],
  orderBy: 'code',
  beforeSave: checkStopsExist,
  // Removing a route also removes its timetable entries.
  afterDelete: async (route) => {
    const schedules = await repos.schedules.list({ routeId: route.id });
    await Promise.all(schedules.map((s) => repos.schedules.delete(s.id)));
  },
});

/** GET /routes/:id returns the route with its stops (in order) and departures. */
async function get(req, res) {
  const route = await repos.routes.get(req.params.id);
  if (!route) throw ApiError.notFound('Route');
  const stops = (await Promise.all((route.stopIds || []).map((id) => repos.stops.get(id)))).filter(Boolean);
  const schedules = await repos.schedules.list({ routeId: route.id }, 'departureTime');
  res.json({ data: { ...route, stops, schedules } });
}

/** GET /routes also supports ?search= matching stop names, so "Gangaramaya" finds its routes. */
async function list(req, res) {
  const search = (req.query.search || '').toString().trim().toLowerCase();
  let routes = await repos.routes.list({}, 'code');
  if (search) {
    const stops = await repos.stops.list();
    const matchingStopIds = new Set(stops.filter((s) => s.name.toLowerCase().includes(search)).map((s) => s.id));
    routes = routes.filter(
      (r) =>
        [r.name, r.code, r.description].some((v) =>
          String(v || '')
            .toLowerCase()
            .includes(search)
        ) || (r.stopIds || []).some((id) => matchingStopIds.has(id))
    );
  }
  res.json({ data: routes, count: routes.length });
}

module.exports = { ...base, get, list };
