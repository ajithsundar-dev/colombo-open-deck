/**
 * @file    Field rules for routes, stops, schedules, bookings and reviews.
 * Layer:   Validation
 */

const { DATE, TIME } = require('./validate');

const DAYS = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];

const routeSchema = {
  name: { type: 'string', required: true, min: 3, max: 80 },
  code: { type: 'string', required: true, min: 2, max: 10 },
  description: { type: 'string', max: 1000 },
  colour: { type: 'string', pattern: /^#[0-9a-fA-F]{6}$/, patternMessage: 'colour must be a hex value like #C62828' },
  durationMinutes: { type: 'integer', required: true, min: 10, max: 600 },
  fareLower: { type: 'number', required: true, min: 0 },
  fareUpper: { type: 'number', required: true, min: 0 },
  stopIds: { type: 'array', required: true, min: 2, items: { type: 'string' } },
  active: { type: 'boolean' },
};

const stopSchema = {
  name: { type: 'string', required: true, min: 2, max: 80 },
  category: {
    type: 'string',
    required: true,
    enum: ['landmark', 'temple', 'park', 'museum', 'market', 'beach', 'shopping', 'heritage'],
  },
  story: { type: 'string', required: true, min: 10, max: 4000 },
  imageUrl: { type: 'string', pattern: /^https?:\/\//, patternMessage: 'imageUrl must be an http(s) URL' },
  lat: { type: 'number', required: true, min: -90, max: 90 },
  lng: { type: 'number', required: true, min: -180, max: 180 },
  openingHours: { type: 'string', max: 120 },
  entryFee: { type: 'string', max: 120 },
  tips: { type: 'array', items: { type: 'string', max: 300 } },
};

const scheduleSchema = {
  routeId: { type: 'string', required: true },
  departureTime: { type: 'string', required: true, pattern: TIME, patternMessage: 'departureTime must be HH:mm (24h)' },
  days: { type: 'array', required: true, min: 1, items: { type: 'string', enum: DAYS } },
  busNumber: { type: 'string', required: true, max: 20 },
  upperSeats: { type: 'integer', required: true, min: 1, max: 80 },
  lowerSeats: { type: 'integer', required: true, min: 1, max: 80 },
};

const bookingSchema = {
  scheduleId: { type: 'string', required: true },
  travelDate: { type: 'string', required: true, pattern: DATE, patternMessage: 'travelDate must be YYYY-MM-DD' },
  deck: { type: 'string', required: true, enum: ['upper', 'lower'] },
  passengers: { type: 'integer', required: true, min: 1, max: 8 },
  seats: {
    type: 'array',
    required: true,
    min: 1,
    max: 8,
    items: { type: 'string', pattern: /^[UL]\d{1,2}$/, patternMessage: 'seat ids look like U1 or L12' },
  },
  contactName: { type: 'string', required: true, min: 2, max: 80 },
  contactPhone: {
    type: 'string',
    required: true,
    pattern: /^\+?\d{9,15}$/,
    patternMessage: 'contactPhone must be 9-15 digits, optionally starting with +',
  },
  clientRef: { type: 'string', max: 64 },
};

const reviewSchema = {
  stopId: { type: 'string', required: true },
  rating: { type: 'integer', required: true, min: 1, max: 5 },
  title: { type: 'string', required: true, min: 2, max: 80 },
  note: { type: 'string', max: 2000 },
  visitedOn: { type: 'string', pattern: DATE, patternMessage: 'visitedOn must be YYYY-MM-DD' },
  isPrivate: { type: 'boolean' },
  clientRef: { type: 'string', max: 64 },
};

module.exports = { routeSchema, stopSchema, scheduleSchema, bookingSchema, reviewSchema, DAYS };
