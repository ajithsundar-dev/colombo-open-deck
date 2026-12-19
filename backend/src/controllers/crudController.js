/**
 * @file    Reusable list/get/create/update/delete handlers for admin resources.
 * Layer:   Controller (generic)
 */

const ApiError = require('../utils/ApiError');
const { validate } = require('../validators/validate');

/**
 * Builds list/get/create/update/remove handlers for a simple admin-managed collection.
 * options.searchFields: fields matched by ?search=
 * options.filterFields: query params used as equality filters
 * options.beforeSave(data, req): extra checks (e.g. referenced docs exist)
 */
function crudController(repo, schema, label, options = {}) {
  const { searchFields = [], filterFields = [], orderBy, beforeSave, afterDelete } = options;

  return {
    async list(req, res) {
      const filters = {};
      for (const f of filterFields) if (req.query[f]) filters[f] = req.query[f];
      let items = await repo.list(filters, orderBy);

      const search = (req.query.search || '').toString().trim().toLowerCase();
      if (search) {
        items = items.filter((item) =>
          searchFields.some((f) =>
            String(item[f] || '')
              .toLowerCase()
              .includes(search)
          )
        );
      }
      res.json({ data: items, count: items.length });
    },

    async get(req, res) {
      const item = await repo.get(req.params.id);
      if (!item) throw ApiError.notFound(label);
      res.json({ data: item });
    },

    async create(req, res) {
      const data = validate(schema, req.body);
      if (beforeSave) await beforeSave(data, req);
      const now = new Date().toISOString();
      const item = await repo.create({ ...data, createdAt: now, updatedAt: now });
      res.status(201).json({ data: item });
    },

    async update(req, res) {
      const existing = await repo.get(req.params.id);
      if (!existing) throw ApiError.notFound(label);
      const data = validate(schema, req.body, { partial: true });
      if (beforeSave) await beforeSave(data, req, existing);
      const item = await repo.update(req.params.id, { ...data, updatedAt: new Date().toISOString() });
      res.json({ data: item });
    },

    async remove(req, res) {
      const existing = await repo.get(req.params.id);
      if (!existing) throw ApiError.notFound(label);
      await repo.delete(req.params.id);
      if (afterDelete) await afterDelete(existing);
      res.status(204).end();
    },
  };
}

module.exports = crudController;
