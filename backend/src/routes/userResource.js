/**
 * @file    Router factory: every request needs a signed-in user.
 * Layer:   Routes
 */

const express = require('express');
const asyncHandler = require('../utils/asyncHandler');
const { requireAuth } = require('../middleware/auth');

/** Every request needs a signed-in user. Used for /bookings and /reviews. */
function userResource(controller) {
  const router = express.Router();
  router.use(requireAuth);
  router.get('/', asyncHandler(controller.list));
  router.get('/:id', asyncHandler(controller.get));
  router.post('/', asyncHandler(controller.create));
  router.put('/:id', asyncHandler(controller.update));
  router.delete('/:id', asyncHandler(controller.remove));
  return router;
}

module.exports = userResource;
