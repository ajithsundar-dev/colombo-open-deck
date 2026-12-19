/**
 * @file    Small schema validator used by the controllers.
 * Layer:   Validation
 */

const ApiError = require('../utils/ApiError');

/**
 * Tiny schema validator so we don't need an extra dependency.
 * Rule options: type ('string'|'number'|'integer'|'boolean'|'array'|'object'),
 * required, min, max (numbers or string/array length), enum, pattern, items (rule for array items).
 *
 * Returns a new object with only the known fields. With { partial: true } (PUT),
 * missing fields are allowed but whatever is sent must still be valid.
 */
function checkValue(field, value, rule) {
  const typeOk = {
    string: () => typeof value === 'string',
    number: () => typeof value === 'number' && Number.isFinite(value),
    integer: () => Number.isInteger(value),
    boolean: () => typeof value === 'boolean',
    array: () => Array.isArray(value),
    object: () => value !== null && typeof value === 'object' && !Array.isArray(value),
  }[rule.type];

  if (typeOk && !typeOk()) return `${field} must be ${rule.type === 'integer' ? 'a whole number' : `a ${rule.type}`}`;

  const size = typeof value === 'string' || Array.isArray(value) ? value.length : value;
  if (rule.min !== undefined && size < rule.min) {
    return typeof value === 'number'
      ? `${field} must be at least ${rule.min}`
      : `${field} must have at least ${rule.min} characters/items`;
  }
  if (rule.max !== undefined && size > rule.max) {
    return typeof value === 'number'
      ? `${field} must be at most ${rule.max}`
      : `${field} must have at most ${rule.max} characters/items`;
  }
  if (rule.enum && !rule.enum.includes(value)) return `${field} must be one of: ${rule.enum.join(', ')}`;
  if (rule.pattern && !rule.pattern.test(value)) return rule.patternMessage || `${field} has an invalid format`;
  if (rule.items && Array.isArray(value)) {
    for (let i = 0; i < value.length; i += 1) {
      const msg = checkValue(`${field}[${i}]`, value[i], rule.items);
      if (msg) return msg;
    }
  }
  return null;
}

function validate(schema, body, { partial = false } = {}) {
  if (body === null || typeof body !== 'object' || Array.isArray(body)) {
    throw ApiError.badRequest('Request body must be a JSON object');
  }

  const errors = {};
  const clean = {};
  for (const [field, rule] of Object.entries(schema)) {
    let value = body[field];
    if (typeof value === 'string') value = value.trim();

    if (value === undefined || value === null || value === '') {
      if (rule.required && !partial) errors[field] = `${field} is required`;
      continue;
    }
    const msg = checkValue(field, value, rule);
    if (msg) errors[field] = msg;
    else clean[field] = value;
  }

  if (Object.keys(errors).length) throw ApiError.validation(errors);
  if (partial && Object.keys(clean).length === 0) throw ApiError.badRequest('Nothing to update');
  return clean;
}

const DATE = /^\d{4}-\d{2}-\d{2}$/;
const TIME = /^([01]\d|2[0-3]):[0-5]\d$/;

module.exports = { validate, DATE, TIME };
