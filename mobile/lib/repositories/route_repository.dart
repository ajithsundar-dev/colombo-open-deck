// Layer:   Repository
// Purpose: Routes, timetable and seat availability: network first, cache fallback.

import '../core/data_result.dart';
import '../core/exceptions.dart';
import '../models/bus_route.dart';
import '../models/schedule.dart';
import '../models/seat_availability.dart';
import '../services/api/api_service.dart';
import '../services/hive/hive_service.dart';

/// Routes and timetable. Network first; falls back to the Hive cache when offline.
class RouteRepository {
  RouteRepository(this._api, this._hive);

  final ApiService _api;
  final HiveService _hive;

  static const _routesKey = 'routes';
  static const _schedulesKey = 'schedules';
  static String _routeKey(String id) => 'route:$id';

  Future<DataResult<List<BusRoute>>> getRoutes() async {
    try {
      final routes = await _api.getRoutes();
      await _hive.putCache(_routesKey, routes.map((r) => r.toJson()).toList());
      return DataResult(routes);
    } on NetworkException {
      final cached = _hive.getCache(_routesKey) as List?;
      if (cached == null) rethrow;
      return DataResult(
        cached.map((e) => BusRoute.fromJson(Map<String, dynamic>.from(e as Map))).toList(),
        fromCache: true,
        cachedAt: _hive.cacheTime(_routesKey),
      );
    }
  }

  Future<DataResult<BusRoute>> getRoute(String id) async {
    try {
      final route = await _api.getRoute(id);
      await _hive.putCache(_routeKey(id), route.toJson());
      return DataResult(route);
    } on NetworkException {
      final cached = _hive.getCache(_routeKey(id));
      if (cached == null) rethrow;
      return DataResult(
        BusRoute.fromJson(Map<String, dynamic>.from(cached as Map)),
        fromCache: true,
        cachedAt: _hive.cacheTime(_routeKey(id)),
      );
    }
  }

  Future<DataResult<List<Schedule>>> getAllSchedules() async {
    try {
      final schedules = await _api.getSchedules();
      await _hive.putCache(_schedulesKey, schedules.map((s) => s.toJson()).toList());
      return DataResult(schedules);
    } on NetworkException {
      final cached = _hive.getCache(_schedulesKey) as List?;
      if (cached == null) rethrow;
      return DataResult(
        cached.map((e) => Schedule.fromJson(Map<String, dynamic>.from(e as Map))).toList(),
        fromCache: true,
        cachedAt: _hive.cacheTime(_schedulesKey),
      );
    }
  }

  /// Live seat map. Not cached: seats change all the time, so offline the picker shows no taken seats.
  Future<SeatAvailability> getAvailability(String scheduleId, String date) => _api.getAvailability(scheduleId, date);
}
