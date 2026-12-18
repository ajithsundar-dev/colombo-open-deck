/**
 * @file    Stops CRUD with search and category filter.
 * Layer:   Controller
 */

const repos = require('../repositories');
const crudController = require('./crudController');
const { stopSchema } = require('../validators/schemas');

module.exports = crudController(repos.stops, stopSchema, 'Stop', {
  searchFields: ['name', 'story', 'category'],
  filterFields: ['category'],
  orderBy: 'name',
});
