/**
 * @file    Loads the Colombo seed data into Firestore (npm run seed).
 * Layer:   Seed script
 */

/**
 * Loads the seed data into Firestore. Safe to run more than once: documents use fixed ids.
 *   npm run seed
 */
require('dotenv').config();
const repos = require('../src/repositories');
const { stops, routes, schedules } = require('./seedData');

async function seedAll(repositories = repos) {
  const now = new Date().toISOString();
  const write = (repo, items) =>
    Promise.all(items.map(({ id, ...data }) => repo.create({ ...data, createdAt: now, updatedAt: now }, id)));

  await write(repositories.stops, stops);
  await write(repositories.routes, routes);
  await write(repositories.schedules, schedules);
  return { stops: stops.length, routes: routes.length, schedules: schedules.length };
}

if (require.main === module) {
  seedAll()
    .then((counts) => {
      console.log('Seeded', counts);
      process.exit(0);
    })
    .catch((err) => {
      console.error('Seeding failed:', err.message);
      process.exit(1);
    });
}

module.exports = seedAll;
