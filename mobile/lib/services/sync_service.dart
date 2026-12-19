// Layer:   Service
// Purpose: Replays the offline queue to the API when the device is back online.

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/exceptions.dart';
import '../models/sync_operation.dart';
import '../repositories/sync_handler.dart';
import 'connectivity_service.dart';
import 'hive/sync_queue.dart';

enum SyncStatus { synced, pending, syncing, offline, error }

/// Sends queued offline writes to the API, oldest first, as soon as the device is back online.
///
/// - Network failure: stop and try again on the next reconnect / retry tick.
/// - Permanent rejection (4xx, e.g. seat taken): drop the operation and tell the user.
/// - Server error (5xx): keep the operation and retry later.
class SyncService extends ChangeNotifier {
  SyncService({
    required SyncQueue queue,
    required ConnectivityService connectivity,
    required Map<SyncEntity, SyncHandler> handlers,
    Duration retryInterval = const Duration(seconds: 30),
  }) : _queue = queue,
       _connectivity = connectivity,
       _handlers = handlers,
       _retryInterval = retryInterval;

  final SyncQueue _queue;
  final ConnectivityService _connectivity;
  final Map<SyncEntity, SyncHandler> _handlers;
  final Duration _retryInterval;

  final _syncedController = StreamController<void>.broadcast();
  final List<StreamSubscription<dynamic>> _subs = [];
  Timer? _retryTimer;

  bool _syncing = false;
  String? _lastError;
  DateTime? _lastSyncedAt;
  final List<String> _rejections = [];

  /// Emits after any successful sync so screens can reload.
  Stream<void> get onSynced => _syncedController.stream;

  int get pendingCount => _queue.length;
  bool get isOnline => _connectivity.isOnline;
  bool get isSyncing => _syncing;
  String? get lastError => _lastError;
  DateTime? get lastSyncedAt => _lastSyncedAt;

  SyncStatus get status {
    if (_syncing) return SyncStatus.syncing;
    if (!isOnline) return SyncStatus.offline;
    if (_lastError != null && pendingCount > 0) return SyncStatus.error;
    if (pendingCount > 0) return SyncStatus.pending;
    return SyncStatus.synced;
  }

  /// Messages for operations the server refused. The UI shows and then clears them.
  List<String> takeRejections() {
    final copy = List<String>.from(_rejections);
    _rejections.clear();
    return copy;
  }

  void start() {
    _subs.add(
      _connectivity.onStatusChange.listen((online) {
        notifyListeners();
        if (online) sync();
      }),
    );
    _subs.add(_queue.changes.listen((_) => notifyListeners()));
    _retryTimer = Timer.periodic(_retryInterval, (_) {
      if (pendingCount > 0 && isOnline) sync();
    });
    sync();
  }

  Future<void> sync() async {
    if (_syncing || !isOnline || pendingCount == 0) return;
    _syncing = true;
    _lastError = null;
    notifyListeners();

    var pushedAny = false;
    try {
      for (final op in _queue.all) {
        final handler = _handlers[op.entity];
        if (handler == null) {
          await _queue.remove(op.id);
          continue;
        }
        try {
          await handler.push(op);
          await _queue.remove(op.id);
          pushedAny = true;
        } on ApiException catch (e) {
          if (e.isPermanent) {
            await handler.onRejected(op, e.message);
            await _queue.remove(op.id);
            _rejections.add('${_label(op)} could not be synced: ${e.message}');
            pushedAny = true;
          } else {
            await _queue.save(op.copyWith(attempts: op.attempts + 1));
            _lastError = e.message;
            break;
          }
        } on AppException catch (e) {
          _lastError = e.message;
          break; // offline again or server unreachable; try later in order
        }
      }
    } finally {
      _syncing = false;
      if (_lastError == null) _lastSyncedAt = DateTime.now();
      notifyListeners();
      if (pushedAny) _syncedController.add(null);
    }
  }

  String _label(SyncOperation op) {
    final what = op.entity == SyncEntity.booking ? 'Booking' : 'Note';
    return switch (op.action) {
      SyncAction.create => 'New $what',
      SyncAction.update => '$what change',
      SyncAction.delete => '$what deletion',
    };
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _retryTimer?.cancel();
    _syncedController.close();
    super.dispose();
  }
}
