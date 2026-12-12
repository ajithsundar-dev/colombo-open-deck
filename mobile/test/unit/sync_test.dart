import 'dart:io';

import 'package:colombo_open_deck/core/exceptions.dart';
import 'package:colombo_open_deck/models/sync_operation.dart';
import 'package:colombo_open_deck/repositories/sync_handler.dart';
import 'package:colombo_open_deck/services/connectivity_service.dart';
import 'package:colombo_open_deck/services/hive/hive_service.dart';
import 'package:colombo_open_deck/services/hive/sync_queue.dart';
import 'package:colombo_open_deck/services/sync_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

class FakeConnectivity extends ConnectivityService {
  bool online = true;
  @override
  bool get isOnline => online;
  @override
  Stream<bool> get onStatusChange => const Stream.empty();
}

class FakeHandler implements SyncHandler {
  final pushed = <SyncOperation>[];
  final rejected = <String>[];
  AppException? failWith;

  @override
  Future<void> push(SyncOperation op) async {
    if (failWith != null) throw failWith!;
    pushed.add(op);
  }

  @override
  Future<void> onRejected(SyncOperation op, String message) async => rejected.add(message);
}

void main() {
  late Directory dir;
  late SyncQueue queue;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('cod_test');
    final hive = HiveService();
    await hive.init(testPath: dir.path);
    queue = SyncQueue(hive);
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
    await Hive.close();
  });

  group('SyncQueue collapsing', () {
    test('editing an offline-created item updates the queued create', () async {
      await queue.enqueueCreate(SyncEntity.booking, 'local-1', {'passengers': 1});
      await queue.enqueueUpdate(SyncEntity.booking, 'local-1', {'passengers': 3});
      expect(queue.length, 1);
      final op = queue.all.single;
      expect(op.action, SyncAction.create);
      expect(op.payload['passengers'], 3);
      expect(op.payload['clientRef'], 'local-1');
    });

    test('deleting an offline-created item removes all its queued work', () async {
      await queue.enqueueCreate(SyncEntity.review, 'local-2', {'rating': 5});
      final needsServer = await queue.enqueueDelete(SyncEntity.review, 'local-2');
      expect(needsServer, isFalse);
      expect(queue.length, 0);
    });

    test('deleting a server item replaces pending updates with one delete', () async {
      await queue.enqueueUpdate(SyncEntity.booking, 'srv-1', {'deck': 'lower'});
      await queue.enqueueUpdate(SyncEntity.booking, 'srv-1', {'passengers': 2});
      expect(queue.length, 1);
      await queue.enqueueDelete(SyncEntity.booking, 'srv-1');
      expect(queue.all.single.action, SyncAction.delete);
    });
  });

  group('SyncService', () {
    test('pushes queued operations in order when online', () async {
      final handler = FakeHandler();
      final sync = SyncService(queue: queue, connectivity: FakeConnectivity(), handlers: {SyncEntity.booking: handler});
      await queue.enqueueCreate(SyncEntity.booking, 'local-a', {});
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await queue.enqueueUpdate(SyncEntity.booking, 'srv-b', {});
      await sync.sync();
      expect(handler.pushed.map((o) => o.entityId), ['local-a', 'srv-b']);
      expect(queue.length, 0);
      expect(sync.status, SyncStatus.synced);
    });

    test('keeps the queue when offline', () async {
      final handler = FakeHandler();
      final connectivity = FakeConnectivity()..online = false;
      final sync = SyncService(queue: queue, connectivity: connectivity, handlers: {SyncEntity.booking: handler});
      await queue.enqueueCreate(SyncEntity.booking, 'local-a', {});
      await sync.sync();
      expect(handler.pushed, isEmpty);
      expect(sync.status, SyncStatus.offline);
    });

    test('drops permanently rejected operations and reports them', () async {
      final handler = FakeHandler()
        ..failWith = const ApiException('Seats already booked: U2', statusCode: 409);
      final sync = SyncService(queue: queue, connectivity: FakeConnectivity(), handlers: {SyncEntity.booking: handler});
      await queue.enqueueCreate(SyncEntity.booking, 'local-a', {});
      await sync.sync();
      expect(queue.length, 0);
      expect(handler.rejected, ['Seats already booked: U2']);
      expect(sync.takeRejections().single, contains('Seats already booked'));
    });

    test('keeps operations for retry on network or server errors', () async {
      final handler = FakeHandler()..failWith = const NetworkException();
      final sync = SyncService(queue: queue, connectivity: FakeConnectivity(), handlers: {SyncEntity.booking: handler});
      await queue.enqueueCreate(SyncEntity.booking, 'local-a', {});
      await sync.sync();
      expect(queue.length, 1);
      expect(sync.status, SyncStatus.error);
    });
  });
}
