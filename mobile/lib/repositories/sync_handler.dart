// Layer:   Repository (interface)
// Purpose: Contract for repositories whose offline writes SyncService can replay.

import '../models/sync_operation.dart';

/// Implemented by repositories whose writes can be queued offline.
abstract interface class SyncHandler {
  /// Sends one queued operation to the API and updates the local cache with the result.
  /// Throws AppException on failure.
  Future<void> push(SyncOperation op);

  /// Called when the server rejected an operation for good (e.g. seat already taken).
  Future<void> onRejected(SyncOperation op, String message);
}
