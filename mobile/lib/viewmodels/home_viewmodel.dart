// Layer:   ViewModel
// Purpose: Home dashboard: next departure countdown, upcoming trips, featured stops.

import 'dart:async';

import '../core/colombo_time.dart';
import '../models/booking.dart';
import '../models/bus_route.dart';
import '../models/schedule.dart';
import '../models/stop.dart';
import '../repositories/booking_repository.dart';
import '../repositories/route_repository.dart';
import '../repositories/stop_repository.dart';
import 'base_viewmodel.dart';

class NextDeparture {
  const NextDeparture(this.route, this.schedule, this.departsAt);
  final BusRoute route;
  final Schedule schedule;
  final DateTime departsAt;
}

class HomeViewModel extends BaseViewModel {
  HomeViewModel(this._routes, this._stops, this._bookings) {
    _syncSub = _bookings.changes.listen((_) => _showCachedBookings());
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => notifyListeners());
  }

  final RouteRepository _routes;
  final StopRepository _stops;
  final BookingRepository _bookings;
  late final StreamSubscription<void> _syncSub;
  late final Timer _ticker;

  List<BusRoute> _routeList = [];
  List<Schedule> _schedules = [];
  List<Stop> _featured = [];
  List<Booking> _upcoming = [];

  List<Stop> get featuredStops => _featured;
  List<Booking> get upcomingBookings => _upcoming;
  List<BusRoute> get routes => _routeList;

  /// Loads the screen data: from the API when online, from the Hive cache when offline.
  Future<void> load() => guard(() async {
        final routes = await _routes.getRoutes();
        final schedules = await _routes.getAllSchedules();
        final stops = await _stops.getStops();
        _routeList = routes.data;
        _schedules = schedules.data;
        _featured = stops.data.take(6).toList();
        setCacheInfo(routes.fromCache || stops.fromCache, routes.cachedAt);
        await _reloadBookings(notify: false);
      });

  void _showCachedBookings() {
    _upcoming = _bookings.cached.where((b) => b.isUpcoming).take(3).toList();
    notifyListeners();
  }

  Future<void> _reloadBookings({bool notify = true}) async {
    final result = await _bookings.getBookings();
    _upcoming = result.data.where((b) => b.isUpcoming).take(3).toList();
    if (notify) notifyListeners();
  }

  /// The next bus leaving on any route, looking up to a week ahead.
  NextDeparture? get nextDeparture {
    if (_routeList.isEmpty || _schedules.isEmpty) return null;
    final now = ColomboTime.now();
    NextDeparture? best;
    for (var dayOffset = 0; dayOffset < 7 && best == null; dayOffset++) {
      final day = ColomboTime.today().add(Duration(days: dayOffset));
      for (final s in _schedules.where((s) => s.runsOn(day))) {
        final at = ColomboTime.combine(ColomboTime.dateKey(day), s.departureTime);
        if (at.isBefore(now)) continue;
        final route = _routeList.where((r) => r.id == s.routeId).firstOrNull;
        if (route == null) continue;
        if (best == null || at.isBefore(best.departsAt)) best = NextDeparture(route, s, at);
      }
    }
    return best;
  }

  Duration? get countdown => nextDeparture?.departsAt.difference(ColomboTime.now());

  @override
  void dispose() {
    _syncSub.cancel();
    _ticker.cancel();
    super.dispose();
  }
}
