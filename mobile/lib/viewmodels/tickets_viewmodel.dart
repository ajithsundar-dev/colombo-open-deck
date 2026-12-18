// Layer:   ViewModel
// Purpose: My tickets: upcoming/past bookings and cancelling.

import 'dart:async';

import '../core/exceptions.dart';
import '../models/booking.dart';
import '../repositories/booking_repository.dart';
import '../services/sync_service.dart';
import 'base_viewmodel.dart';

/// "My tickets": all of the user's bookings, readable offline.
class TicketsViewModel extends BaseViewModel {
  TicketsViewModel(this._repo, SyncService sync) {
    _syncSub = sync.onSynced.listen((_) => load(silent: true));
    _changeSub = _repo.changes.listen((_) {
      _bookings = _repo.cached;
      notifyListeners();
    });
  }

  final BookingRepository _repo;
  late final StreamSubscription<void> _syncSub;
  late final StreamSubscription<void> _changeSub;
  List<Booking> _bookings = [];

  List<Booking> get upcoming => _bookings.where((b) => b.isUpcoming).toList();
  List<Booking> get past => _bookings.where((b) => !b.isUpcoming).toList().reversed.toList();

  Booking? byId(String id) => _bookings.where((b) => b.id == id).firstOrNull;

  /// Loads the screen data: from the API when online, from the Hive cache when offline.
  Future<void> load({bool silent = false}) => guard(() async {
        final result = await _repo.getBookings();
        _bookings = result.data;
        setCacheInfo(result.fromCache, result.cachedAt);
      }, silent: silent);

  /// Cancels (deletes) a booking. Returns an error message or null.
  Future<String?> cancel(Booking booking) async {
    try {
      if (booking.syncState == BookingSyncState.failed && booking.isLocal) {
        await _repo.discardFailed(booking);
      } else {
        await _repo.delete(booking);
      }
      _bookings = _bookings.where((b) => b.id != booking.id).toList();
      notifyListeners();
      return null;
    } on AppException catch (e) {
      return e.message;
    }
  }

  @override
  void dispose() {
    _syncSub.cancel();
    _changeSub.cancel();
    super.dispose();
  }
}
