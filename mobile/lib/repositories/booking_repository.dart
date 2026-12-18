// Layer:   Repository
// Purpose: Bookings CRUD: online via the API, offline via the Hive cache and sync queue.

import 'dart:async';

import 'package:uuid/uuid.dart';

import '../core/app_config.dart';
import '../core/data_result.dart';
import '../core/exceptions.dart';
import '../models/booking.dart';
import '../models/sync_operation.dart';
import '../services/api/api_service.dart';
import '../services/hive/hive_service.dart';
import '../services/hive/sync_queue.dart';
import 'sync_handler.dart';

/// Result of a write: the booking as stored on the device, and whether it is waiting to sync.
typedef WriteResult<T> = ({T item, bool queued});

/// Bookings with full CRUD. Every booking is cached in Hive so tickets (and their QR codes) work offline.
/// When the API cannot be reached, writes go into the [SyncQueue] and are sent later by SyncService.
class BookingRepository implements SyncHandler {
  BookingRepository(this._api, this._hive, this._queue, {required bool Function() isOnline}) : _isOnline = isOnline;

  final ApiService _api;
  final HiveService _hive;
  final SyncQueue _queue;
  final bool Function() _isOnline;
  static const _key = 'user:bookings';
  static const _uuid = Uuid();
  final _changes = StreamController<void>.broadcast();

  /// Fires after the user's data changes on the device (a write or a sync), so open screens can refresh.
  Stream<void> get changes => _changes.stream;

  void _notify() => _changes.add(null);

  List<Booking> get cached {
    final raw = _hive.getCache(_key) as List? ?? const [];
    return raw.map((e) => Booking.fromJson(Map<String, dynamic>.from(e as Map))).toList()
      ..sort((a, b) => a.departsAt.compareTo(b.departsAt));
  }

  Future<void> _saveAll(List<Booking> bookings) => _hive.putCache(_key, bookings.map((b) => b.toJson()).toList());

  Future<void> _upsert(Booking booking, {String? replaceId}) async {
    final list = cached.where((b) => b.id != booking.id && b.id != replaceId).toList()..add(booking);
    await _saveAll(list);
    _notify();
  }

  Future<void> _removeLocal(String id) async {
    await _saveAll(cached.where((b) => b.id != id).toList());
    _notify();
  }

  /// Loads from the API, keeping local changes that have not synced yet.
  Future<DataResult<List<Booking>>> getBookings() async {
    if (!_isOnline()) return DataResult(cached, fromCache: true, cachedAt: _hive.cacheTime(_key));
    try {
      final server = await _api.getBookings();
      final local = cached;
      final merged = <Booking>[
        for (final b in server)
          if (!_queue.hasPendingDelete(b.id))
            _queue.hasPendingFor(b.id) ? local.firstWhere((l) => l.id == b.id, orElse: () => b) : b,
        ...local.where((l) => l.isLocal),
      ];
      await _saveAll(merged);
      return DataResult(cached);
    } on NetworkException {
      return DataResult(cached, fromCache: true, cachedAt: _hive.cacheTime(_key));
    }
  }

  Future<WriteResult<Booking>> create(Booking draft) async {
    if (_isOnline()) {
      try {
        final saved = await _api.createBooking(draft.toRequestJson());
        await _upsert(saved);
        return (item: saved, queued: false);
      } on NetworkException {
        // fall through to offline path
      }
    }
    final localId = '${AppConfig.localIdPrefix}${_uuid.v4()}';
    final local = Booking.fromJson({
      ...draft.toJson(),
      'id': localId,
      'ticketCode': null,
      'syncState': BookingSyncState.pending.name,
      'createdAt': DateTime.now().toIso8601String(),
    });
    await _upsert(local);
    await _queue.enqueueCreate(SyncEntity.booking, localId, draft.toRequestJson());
    return (item: local, queued: true);
  }

  Future<WriteResult<Booking>> update(Booking booking) async {
    if (!booking.isLocal && _isOnline()) {
      try {
        final saved = await _api.updateBooking(booking.id, booking.toRequestJson());
        await _upsert(saved);
        return (item: saved, queued: false);
      } on NetworkException {
        // queue below
      }
    }
    final pending = booking.copyWith(syncState: BookingSyncState.pending, clearError: true);
    await _upsert(pending);
    await _queue.enqueueUpdate(SyncEntity.booking, booking.id, booking.toRequestJson());
    return (item: pending, queued: true);
  }

  Future<bool> delete(Booking booking) async {
    if (!booking.isLocal && _isOnline()) {
      try {
        await _api.deleteBooking(booking.id);
        await _removeLocal(booking.id);
        return false;
      } on NetworkException {
        // queue below
      } on ApiException catch (e) {
        if (!e.isNotFound) rethrow; // already gone on the server
        await _removeLocal(booking.id);
        return false;
      }
    }
    await _removeLocal(booking.id);
    return _queue.enqueueDelete(SyncEntity.booking, booking.id);
  }

  @override
  Future<void> push(SyncOperation op) async {
    switch (op.action) {
      case SyncAction.create:
        final saved = await _api.createBooking(op.payload);
        await _upsert(saved, replaceId: op.entityId);
      case SyncAction.update:
        final saved = await _api.updateBooking(op.entityId, op.payload);
        await _upsert(saved);
      case SyncAction.delete:
        try {
          await _api.deleteBooking(op.entityId);
        } on ApiException catch (e) {
          if (!e.isNotFound) rethrow;
        }
    }
  }

  @override
  Future<void> onRejected(SyncOperation op, String message) async {
    final match = cached.where((b) => b.id == op.entityId);
    if (match.isEmpty) return;
    await _upsert(match.first.copyWith(syncState: BookingSyncState.failed, syncError: message));
  }

  /// Removes a booking that failed to sync (e.g. its seats were taken by someone else).
  Future<void> discardFailed(Booking booking) => _removeLocal(booking.id);
}
