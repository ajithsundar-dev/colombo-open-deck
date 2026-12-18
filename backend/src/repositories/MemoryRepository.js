/**
 * @file    In-memory CRUD with the same interface, used by tests.
 * Layer:   Repository (data access)
 */

const crypto = require('crypto');
const { sortBy } = require('./FirestoreRepository');

/**
 * Same interface as FirestoreRepository but keeps data in memory.
 * Used by the automated tests and for running the API without Firebase (DATA_STORE=memory).
 */
class MemoryRepository {
  constructor(collectionName) {
    this.collectionName = collectionName;
    this.items = new Map();
  }

  async list(filters = {}, orderBy) {
    const items = [...this.items.values()].filter((item) =>
      Object.entries(filters).every(([field, value]) => value === undefined || item[field] === value)
    );
    return orderBy ? sortBy(items, orderBy) : items.map((i) => ({ ...i }));
  }

  async get(id) {
    const item = this.items.get(id);
    return item ? { ...item } : null;
  }

  async create(data, id = crypto.randomUUID()) {
    const item = { id, ...data };
    this.items.set(id, item);
    return { ...item };
  }

  async update(id, data) {
    const updated = { ...this.items.get(id), ...data, id };
    this.items.set(id, updated);
    return { ...updated };
  }

  async delete(id) {
    this.items.delete(id);
  }

  clear() {
    this.items.clear();
  }
}

module.exports = MemoryRepository;
