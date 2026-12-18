/**
 * @file    CRUD over one Firestore collection.
 * Layer:   Repository (data access)
 */

const { initFirebase } = require('../config/firebase');

/** CRUD over one Firestore collection. Documents come back as plain objects with an `id`. */
class FirestoreRepository {
  constructor(collectionName) {
    this.collectionName = collectionName;
  }

  get collection() {
    return initFirebase().firestore().collection(this.collectionName);
  }

  static toObject(doc) {
    return { id: doc.id, ...doc.data() };
  }

  /** filters: { field: value } equality filters; orderBy: field name (sorted in memory). */
  async list(filters = {}, orderBy) {
    let query = this.collection;
    for (const [field, value] of Object.entries(filters)) {
      if (value !== undefined) query = query.where(field, '==', value);
    }
    const snapshot = await query.get();
    const items = snapshot.docs.map(FirestoreRepository.toObject);
    return orderBy ? sortBy(items, orderBy) : items;
  }

  async get(id) {
    const doc = await this.collection.doc(id).get();
    return doc.exists ? FirestoreRepository.toObject(doc) : null;
  }

  async create(data, id) {
    const ref = id ? this.collection.doc(id) : this.collection.doc();
    await ref.set(data);
    return { id: ref.id, ...data };
  }

  async update(id, data) {
    const ref = this.collection.doc(id);
    await ref.update(data);
    return FirestoreRepository.toObject(await ref.get());
  }

  async delete(id) {
    await this.collection.doc(id).delete();
  }
}

function sortBy(items, field) {
  const desc = field.startsWith('-');
  const key = desc ? field.slice(1) : field;
  return [...items].sort((a, b) => {
    if (a[key] === b[key]) return 0;
    const result = a[key] > b[key] ? 1 : -1;
    return desc ? -result : result;
  });
}

module.exports = { FirestoreRepository, sortBy };
