/**
 * @file    Turns every error into a JSON error response.
 * Layer:   Middleware
 */

const ApiError = require('../utils/ApiError');

function notFound(req, res, next) {
  next(new ApiError(404, 'ROUTE_NOT_FOUND', `No endpoint for ${req.method} ${req.originalUrl}`));
}

// eslint-disable-next-line no-unused-vars
function errorHandler(err, req, res, next) {
  if (err.type === 'entity.parse.failed') {
    err = ApiError.badRequest('Request body is not valid JSON');
  }

  const status = err instanceof ApiError ? err.status : 500;
  if (status >= 500) {
    console.error(`[error] ${req.method} ${req.originalUrl}: ${err.message}`);
    console.error(err.stack);
  }

  res.status(status).json({
    error: {
      code: err instanceof ApiError ? err.code : 'INTERNAL_ERROR',
      message: status >= 500 ? 'Something went wrong on the server' : err.message,
      ...(err.details ? { details: err.details } : {}),
    },
  });
}

module.exports = { notFound, errorHandler };
