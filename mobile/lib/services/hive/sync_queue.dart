// Layer:   Service (local storage)
// Purpose: Persistent queue of offline writes, with collapsing of repeated edits.

import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../models/sync_operation.dart';
import 'hive_service.dart';

/// The offline write queue, persisted in Hive so it survives app restarts.
///
/// Operations on the same item are collapsed so the server only sees what is needed:
/// editing a booking that was created offline just changes the queued create,
/// and deleting it removes the queued work entirely.
class SyncQueue {
  SyncQueue(this._hive);

  final HiveService _hive;
  static const _uuid = Uuid();

  List<SyncOperation> get all {
    final ops = _hive.queue.map(SyncOperation.fromJson).toList();
    ops.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return ops;
  }

  int get length => _hive.queue.length;

  /// Fires whenever the queue changes.
  Stream<BoxEvent> get changes => _hive.queueBox.watch();

  bool hasPendingFor(String entityId) => all.any((op) => op.entityId == entityId);

  bool hasPendingDelete(String entityId) => all.any((op) => op.entityId == entityId && op.action == SyncAction.delete);

  Future<void> _put(SyncOperation op) => _hive.putQueued(op.id, op.toJson());

  Future<void> remove(String opId) => _hive.removeQueued(opId);

  Future<void> save(SyncOperation op) => _put(op);

  Future<void> enqueueCreate(SyncEntity entity, String localId, Map<String, dynamic> payload) => _put(
    SyncOperation(
      id: _uuid.v4(),
      entity: entity,
      action: SyncAction.create,
      entityId: localId,
      payload: {...payload, 'clientRef': localId},
      createdAt: DateTime.now(),
    ),
  );

  Future<void> enqueueUpdate(SyncEntity entity, String entityId, Map<String, dynamic> payload) async {
    final existing = all.where((op) => op.entityId == entityId && op.action != SyncAction.delete).toList();
    if (existing.isNotEmpty) {
      final op = existing.first;
      await _put(op.copyWith(payload: {...op.payload, ...payload}));
      return;
    }
    await _put(
      SyncOperation(
        id: _uuid.v4(),
        entity: entity,
        action: SyncAction.update,
        entityId: entityId,
        payload: payload,
        createdAt: DateTime.now(),
      ),
    );
  }

  /// Returns true if a delete still has to be sent to the server.
  Future<bool> enqueueDelete(SyncEntity entity, String entityId) async {
    final related = all.where((op) => op.entityId == entityId).toList();
    final createdOffline = related.any((op) => op.action == SyncAction.create);
    for (final op in related) {
      await remove(op.id);
    }
    if (createdOffline) return false;
    await _put(
      SyncOperation(
        id: _uuid.v4(),
        entity: entity,
        action: SyncAction.delete,
        entityId: entityId,
        payload: const {},
        createdAt: DateTime.now(),
      ),
    );
    return true;
  }
}
