const { FirestoreRepository } = require('./FirestoreRepository');
const MemoryRepository = require('./MemoryRepository');

const COLLECTIONS = ['routes', 'stops', 'schedules', 'bookings', 'reviews'];

function useMemory() {
  return process.env.DATA_STORE === 'memory';
}

const Repo = useMemory() ? MemoryRepository : FirestoreRepository;

/** One repository per collection, e.g. repositories.routes.list() */
const repositories = Object.fromEntries(COLLECTIONS.map((name) => [name, new Repo(name)]));

module.exports = repositories;
