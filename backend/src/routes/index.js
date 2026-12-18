/**
 * @file    Maps /api/v1 URLs to controllers.
 * Layer:   Routes
 */

const express = require('express');
const asyncHandler = require('../utils/asyncHandler');
const adminResource = require('./adminResource');
const userResource = require('./userResource');

const routes = require('../controllers/routesController');
const stops = require('../controllers/stopsController');
const schedules = require('../controllers/schedulesController');
const bookings = require('../controllers/bookingsController');
const reviews = require('../controllers/reviewsController');

const api = express.Router();

api.use('/routes', adminResource(routes));
api.use('/stops', adminResource(stops));
api.use(
  '/schedules',
  adminResource(schedules, (router) => {
    router.get('/:id/availability', asyncHandler(schedules.availability));
  })
);
api.use('/bookings', userResource(bookings));
api.use('/reviews', userResource(reviews));

module.exports = api;
