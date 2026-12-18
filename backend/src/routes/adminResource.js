/**
 * @file    Router factory: public reads, admin-only writes.
 * Layer:   Routes
 */

const express = require('express');
const asyncHandler = require('../utils/asyncHandler');
const { requireAuth, requireAdmin } = require('../middleware/auth');

/** Public reads, admin-only writes. Used for /routes, /stops and /schedules. */
function adminResource(controller, extra) {
  const router = express.Router();
  if (extra) extra(router);
  router.get('/', asyncHandler(controller.list));
  router.get('/:id', asyncHandler(controller.get));
  router.post('/', requireAuth, requireAdmin, asyncHandler(controller.create));
  router.put('/:id', requireAuth, requireAdmin, asyncHandler(controller.update));
  router.delete('/:id', requireAuth, requireAdmin, asyncHandler(controller.remove));
  return router;
}

module.exports = adminResource;
