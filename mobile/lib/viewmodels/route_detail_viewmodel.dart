// Layer:   ViewModel
// Purpose: One route with its stops and today's departures.

import '../core/colombo_time.dart';
import '../models/bus_route.dart';
import '../models/schedule.dart';
import '../repositories/route_repository.dart';
import 'base_viewmodel.dart';

class RouteDetailViewModel extends BaseViewModel {
  RouteDetailViewModel(this._routes, this.routeId);

  final RouteRepository _routes;
  final String routeId;
  BusRoute? _route;

  BusRoute? get route => _route;

  /// Today's departures that run today, in time order.
  List<Schedule> get todaysDepartures {
    final today = ColomboTime.today();
    return (_route?.schedules ?? []).where((s) => s.runsOn(today)).toList()
      ..sort((a, b) => a.departureTime.compareTo(b.departureTime));
  }

  /// First departure today that hasn't left yet.
  Schedule? get nextToday {
    final now = ColomboTime.now();
    final date = ColomboTime.dateKey(now);
    for (final s in todaysDepartures) {
      if (ColomboTime.combine(date, s.departureTime).isAfter(now)) return s;
    }
    return null;
  }

  /// Loads the screen data: from the API when online, from the Hive cache when offline.
  Future<void> load() => guard(() async {
        final result = await _routes.getRoute(routeId);
        _route = result.data;
        setCacheInfo(result.fromCache, result.cachedAt);
      });
}
