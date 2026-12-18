// Layer:   Repository
// Purpose: Reviews/notes CRUD: online via the API, offline via the Hive cache and sync queue.

import 'dart:async';

import 'package:uuid/uuid.dart';

import '../core/app_config.dart';
import '../core/data_result.dart';
import '../core/exceptions.dart';
import '../models/app_user.dart';
import '../models/review.dart';
import '../models/sync_operation.dart';
import '../services/api/api_service.dart';
import '../services/hive/hive_service.dart';
import '../services/hive/sync_queue.dart';
import 'booking_repository.dart' show WriteResult;
import 'sync_handler.dart';

/// Reviews and private trip notes per stop, with full CRUD and offline queueing.
/// Cached per stop in Hive (`user:reviews:{stopId}`).
class ReviewRepository implements SyncHandler {
  ReviewRepository(this._api, this._hive, this._queue, {required bool Function() isOnline}) : _isOnline = isOnline;

  final ApiService _api;
  final HiveService _hive;
  final SyncQueue _queue;
  final bool Function() _isOnline;
  static const _uuid = Uuid();
  final _changes = StreamController<void>.broadcast();

  /// Fires after the user's data changes on the device (a write or a sync), so open screens can refresh.
  Stream<void> get changes => _changes.stream;

  void _notify() => _changes.add(null);
  static const _mineKey = 'user:reviews:mine';

  static String _key(String stopId) => 'user:reviews:$stopId';

  List<Review> _cachedFor(String key) {
    final raw = _hive.getCache(key) as List? ?? const [];
    return raw.map((e) => Review.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  Future<void> _save(String key, List<Review> reviews) =>
      _hive.putCache(key, reviews.map((r) => r.toJson()).toList());

  /// Adds or replaces a review in both the stop's list and "my notes".
  Future<void> _upsert(Review review, {String? replaceId}) async {
    for (final key in [_key(review.stopId), _mineKey]) {
      final list = _cachedFor(key).where((r) => r.id != review.id && r.id != replaceId).toList()
        ..insert(0, review);
      await _save(key, list);
    }
    _notify();
  }

  Future<void> _removeLocal(Review review) async {
    for (final key in [_key(review.stopId), _mineKey]) {
      await _save(key, _cachedFor(key).where((r) => r.id != review.id).toList());
    }
    _notify();
  }

  List<Review> _mergeWithPending(List<Review> server, List<Review> local) => [
        ...local.where((l) => l.isLocal),
        for (final r in server)
          if (!_queue.hasPendingDelete(r.id))
            _queue.hasPendingFor(r.id) ? local.firstWhere((l) => l.id == r.id, orElse: () => r) : r,
      ];

  double? _average(List<Review> reviews) {
    final ratings = reviews.where((r) => !r.isPrivate).map((r) => r.rating).toList();
    if (ratings.isEmpty) return null;
    return ratings.reduce((a, b) => a + b) / ratings.length;
  }

  Future<DataResult<(List<Review>, double?)>> getForStop(String stopId) async {
    final key = _key(stopId);
    if (_isOnline()) {
      try {
        final (server, _) = await _api.getReviews(stopId: stopId);
        final merged = _mergeWithPending(server, _cachedFor(key));
        await _save(key, merged);
        return DataResult((merged, _average(merged)));
      } on NetworkException {
        // use cache
      }
    }
    final cached = _cachedFor(key);
    return DataResult((cached, _average(cached)), fromCache: true, cachedAt: _hive.cacheTime(key));
  }

  Future<DataResult<List<Review>>> getMine() async {
    if (_isOnline()) {
      try {
        final (server, _) = await _api.getReviews(mine: true);
        final merged = _mergeWithPending(server, _cachedFor(_mineKey));
        await _save(_mineKey, merged);
        return DataResult(merged);
      } on NetworkException {
        // use cache
      }
    }
    return DataResult(_cachedFor(_mineKey), fromCache: true, cachedAt: _hive.cacheTime(_mineKey));
  }

  Future<WriteResult<Review>> create(Review draft, AppUser user) async {
    if (_isOnline()) {
      try {
        final saved = await _api.createReview(draft.toRequestJson());
        await _upsert(saved);
        return (item: saved, queued: false);
      } on NetworkException {
        // offline path
      }
    }
    final localId = '${AppConfig.localIdPrefix}${_uuid.v4()}';
    final local = Review.fromJson({
      ...draft.toJson(),
      'id': localId,
      'userId': user.uid,
      'userName': user.displayName,
      'pendingSync': true,
      'createdAt': DateTime.now().toIso8601String(),
    });
    await _upsert(local);
    await _queue.enqueueCreate(SyncEntity.review, localId, draft.toRequestJson());
    return (item: local, queued: true);
  }

  Future<WriteResult<Review>> update(Review review) async {
    if (!review.isLocal && _isOnline()) {
      try {
        final saved = await _api.updateReview(review.id, review.toRequestJson());
        await _upsert(saved);
        return (item: saved, queued: false);
      } on NetworkException {
        // queue
      }
    }
    final pending = Review.fromJson({...review.toJson(), 'pendingSync': true});
    await _upsert(pending);
    final payload = review.toRequestJson()..remove('stopId');
    await _queue.enqueueUpdate(SyncEntity.review, review.id, payload);
    return (item: pending, queued: true);
  }

  Future<bool> delete(Review review) async {
    if (!review.isLocal && _isOnline()) {
      try {
        await _api.deleteReview(review.id);
        await _removeLocal(review);
        return false;
      } on NetworkException {
        // queue
      } on ApiException catch (e) {
        if (!e.isNotFound) rethrow;
        await _removeLocal(review);
        return false;
      }
    }
    await _removeLocal(review);
    return _queue.enqueueDelete(SyncEntity.review, review.id);
  }

  @override
  Future<void> push(SyncOperation op) async {
    switch (op.action) {
      case SyncAction.create:
        final saved = await _api.createReview(op.payload);
        await _upsert(saved, replaceId: op.entityId);
      case SyncAction.update:
        final saved = await _api.updateReview(op.entityId, op.payload);
        await _upsert(saved);
      case SyncAction.delete:
        try {
          await _api.deleteReview(op.entityId);
        } on ApiException catch (e) {
          if (!e.isNotFound) rethrow;
        }
    }
  }

  @override
  Future<void> onRejected(SyncOperation op, String message) async {
    // A rejected note is removed locally; SyncService reports the message to the user.
    final match = _cachedFor(_mineKey).where((r) => r.id == op.entityId);
    if (match.isNotEmpty && op.action == SyncAction.create) await _removeLocal(match.first);
  }
}
