/**
 * @file    Passes async handler errors to the error middleware.
 * Layer:   Utility
 */

/** Wraps an async Express handler so rejected promises reach the error middleware. */
module.exports = (fn) => (req, res, next) => Promise.resolve(fn(req, res, next)).catch(next);
