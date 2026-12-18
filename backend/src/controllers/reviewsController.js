/**
 * @file    Reviews/notes CRUD; private notes visible only to their author.
 * Layer:   Controller
 */

const repos = require('../repositories');
const ApiError = require('../utils/ApiError');
const { validate } = require('../validators/validate');
const { reviewSchema } = require('../validators/schemas');

function canSee(review, user) {
  return !review.isPrivate || review.userId === user.uid || user.admin;
}

async function loadOwnReview(req) {
  const review = await repos.reviews.get(req.params.id);
  if (!review || !canSee(review, req.user)) throw ApiError.notFound('Review');
  if (review.userId !== req.user.uid && !req.user.admin) throw ApiError.forbidden('You can only change your own notes');
  return review;
}

/** GET /reviews?stopId=...&mine=true  Public reviews plus your own private notes. */
async function list(req, res) {
  const filters = { stopId: req.query.stopId || undefined };
  if (req.query.mine === 'true') filters.userId = req.user.uid;
  const reviews = (await repos.reviews.list(filters, '-createdAt')).filter((r) => canSee(r, req.user));
  const publicRatings = reviews.filter((r) => !r.isPrivate).map((r) => r.rating);
  const averageRating = publicRatings.length
    ? Math.round((publicRatings.reduce((a, b) => a + b, 0) / publicRatings.length) * 10) / 10
    : null;
  res.json({ data: reviews, count: reviews.length, averageRating });
}

/** GET /reviews/:id - one review (private notes only for their author). */
async function get(req, res) {
  const review = await repos.reviews.get(req.params.id);
  if (!review || !canSee(review, req.user)) throw ApiError.notFound('Review');
  res.json({ data: review });
}

/** POST /reviews - adds a review or private note to a stop (201). */
async function create(req, res) {
  const data = validate(reviewSchema, req.body);
  if (!(await repos.stops.get(data.stopId))) throw ApiError.validation({ stopId: 'Unknown stop' });

  if (data.clientRef) {
    const [existing] = await repos.reviews.list({ userId: req.user.uid, clientRef: data.clientRef });
    if (existing) return res.status(200).json({ data: existing, duplicate: true });
  }

  const now = new Date().toISOString();
  const review = await repos.reviews.create({
    isPrivate: false,
    ...data,
    userId: req.user.uid,
    userName: req.user.name,
    createdAt: now,
    updatedAt: now,
  });
  return res.status(201).json({ data: review });
}

/** PUT /reviews/:id - edits the user's own review. */
async function update(req, res) {
  const existing = await loadOwnReview(req);
  const changes = validate(reviewSchema, req.body, { partial: true });
  delete changes.clientRef;
  if (changes.stopId && changes.stopId !== existing.stopId) {
    throw ApiError.validation({ stopId: 'A note cannot be moved to another stop' });
  }
  const review = await repos.reviews.update(existing.id, { ...changes, updatedAt: new Date().toISOString() });
  res.json({ data: review });
}

/** DELETE /reviews/:id - deletes the user's own review (204). */
async function remove(req, res) {
  const existing = await loadOwnReview(req);
  await repos.reviews.delete(existing.id);
  res.status(204).end();
}

module.exports = { list, get, create, update, remove };
