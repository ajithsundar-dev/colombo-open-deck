// Layer:   Repository
// Purpose: Stops: network first, cache fallback, and saved stops for offline reading.

import '../core/data_result.dart';
import '../core/exceptions.dart';
import '../models/stop.dart';
import '../services/api/api_service.dart';
import '../services/hive/hive_service.dart';

/// Stops and attractions. Saved stops are kept in their own Hive box so they stay readable offline
/// even if the general cache is cleared.
class StopRepository {
  StopRepository(this._api, this._hive);

  final ApiService _api;
  final HiveService _hive;
  static const _stopsKey = 'stops';

  Future<DataResult<List<Stop>>> getStops() async {
    try {
      final stops = await _api.getStops();
      await _hive.putCache(_stopsKey, stops.map((s) => s.toJson()).toList());
      // Keep saved copies fresh
      for (final s in stops.where((s) => _hive.isStopSaved(s.id))) {
        await _hive.saveStop(s.id, s.toJson());
      }
      return DataResult(stops);
    } on NetworkException {
      final cached = _hive.getCache(_stopsKey) as List?;
      if (cached != null) {
        return DataResult(
          cached.map((e) => Stop.fromJson(Map<String, dynamic>.from(e as Map))).toList(),
          fromCache: true,
          cachedAt: _hive.cacheTime(_stopsKey),
        );
      }
      final saved = savedStops;
      if (saved.isEmpty) rethrow;
      return DataResult(saved, fromCache: true);
    }
  }

  List<Stop> get savedStops => _hive.savedStops.map(Stop.fromJson).toList()..sort((a, b) => a.name.compareTo(b.name));

  bool isSaved(String id) => _hive.isStopSaved(id);

  Future<bool> toggleSaved(Stop stop) async {
    if (isSaved(stop.id)) {
      await _hive.unsaveStop(stop.id);
      return false;
    }
    await _hive.saveStop(stop.id, stop.toJson());
    return true;
  }
}
