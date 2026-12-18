// Layer:   ViewModel
// Purpose: Routes list with search by route or stop name.

import '../models/bus_route.dart';
import '../models/stop.dart';
import '../repositories/route_repository.dart';
import '../repositories/stop_repository.dart';
import 'base_viewmodel.dart';

/// Routes list with search by route name, code or any stop on the route.
class RoutesViewModel extends BaseViewModel {
  RoutesViewModel(this._routes, this._stops);

  final RouteRepository _routes;
  final StopRepository _stops;

  List<BusRoute> _all = [];
  Map<String, Stop> _stopsById = {};
  String _query = '';

  String get query => _query;

  List<BusRoute> get routes {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _all;
    return _all.where((r) {
      final inRoute = [r.name, r.code, r.description].any((v) => v.toLowerCase().contains(q));
      final inStops = r.stopIds.any((id) => (_stopsById[id]?.name.toLowerCase() ?? '').contains(q));
      return inRoute || inStops;
    }).toList();
  }

  List<Stop> stopsFor(BusRoute route) => route.stopIds.map((id) => _stopsById[id]).whereType<Stop>().toList();

  void search(String value) {
    _query = value;
    notifyListeners();
  }

  /// Loads the screen data: from the API when online, from the Hive cache when offline.
  Future<void> load({bool silent = false}) => guard(() async {
        final routes = await _routes.getRoutes();
        final stops = await _stops.getStops();
        _all = routes.data;
        _stopsById = {for (final s in stops.data) s.id: s};
        setCacheInfo(routes.fromCache, routes.cachedAt);
      }, silent: silent);
}
