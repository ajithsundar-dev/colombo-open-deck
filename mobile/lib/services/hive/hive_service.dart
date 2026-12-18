// Layer:   Service (local storage)
// Purpose: Hive boxes for the offline cache, saved stops, sync queue and settings.

import 'dart:convert';

import 'package:hive_flutter/hive_flutter.dart';

/// Local storage. Values are stored as JSON strings so no generated Hive adapters are needed.
///
/// Boxes:
///  - cache:      API responses (routes, stops, schedules, bookings, reviews) for offline reading
///  - savedStops: ids of stops the user saved for offline reading
///  - syncQueue:  writes made offline, in order
///  - settings:   server address and other preferences
class HiveService {
  static const _cacheBox = 'cache';
  static const _savedStopsBox = 'savedStops';
  static const _queueBox = 'syncQueue';
  static const _settingsBox = 'settings';

  late Box<String> _cache;
  late Box<String> _savedStops;
  late Box<String> _queue;
  late Box<String> _settings;

  /// [testPath] lets unit tests use a temporary folder instead of the app documents directory.
  Future<void> init({String? testPath}) async {
    if (testPath != null) {
      Hive.init(testPath);
    } else {
      await Hive.initFlutter();
    }
    _cache = await Hive.openBox<String>(_cacheBox);
    _savedStops = await Hive.openBox<String>(_savedStopsBox);
    _queue = await Hive.openBox<String>(_queueBox);
    _settings = await Hive.openBox<String>(_settingsBox);
  }

  // Cache: keyed JSON documents with the time they were saved
  Future<void> putCache(String key, Object json) =>
      _cache.put(key, jsonEncode({'savedAt': DateTime.now().toIso8601String(), 'data': json}));

  dynamic getCache(String key) {
    final raw = _cache.get(key);
    if (raw == null) return null;
    return (jsonDecode(raw) as Map)['data'];
  }

  DateTime? cacheTime(String key) {
    final raw = _cache.get(key);
    if (raw == null) return null;
    return DateTime.tryParse((jsonDecode(raw) as Map)['savedAt'] as String);
  }

  Future<void> removeCache(String key) => _cache.delete(key);

  /// Clears cached API data for the signed-in user (bookings and notes) on sign out.
  Future<void> clearUserData() async {
    final keys = _cache.keys.where((k) => k.toString().startsWith('user:')).toList();
    await _cache.deleteAll(keys);
    await _queue.clear();
  }

  // Saved stops
  Set<String> get savedStopIds => _savedStops.keys.cast<String>().toSet();
  bool isStopSaved(String id) => _savedStops.containsKey(id);
  Future<void> saveStop(String id, Object json) => _savedStops.put(id, jsonEncode(json));
  Future<void> unsaveStop(String id) => _savedStops.delete(id);
  List<Map<String, dynamic>> get savedStops =>
      _savedStops.values.map((v) => Map<String, dynamic>.from(jsonDecode(v) as Map)).toList();

  // Sync queue (insertion ordered)
  List<Map<String, dynamic>> get queue =>
      _queue.values.map((v) => Map<String, dynamic>.from(jsonDecode(v) as Map)).toList();
  Future<void> putQueued(String id, Map<String, dynamic> json) => _queue.put(id, jsonEncode(json));
  Future<void> removeQueued(String id) => _queue.delete(id);
  Box<String> get queueBox => _queue;

  // Settings
  String? getSetting(String key) => _settings.get(key);
  Future<void> setSetting(String key, String value) => _settings.put(key, value);
}
