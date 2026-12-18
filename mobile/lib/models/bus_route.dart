// Layer:   Model
// Purpose: A bus route with fares, stops and departures.

import 'schedule.dart';
import 'stop.dart';

class BusRoute {
  const BusRoute({
    required this.id,
    required this.code,
    required this.name,
    required this.description,
    required this.colour,
    required this.durationMinutes,
    required this.fareLower,
    required this.fareUpper,
    required this.stopIds,
    this.stops = const [],
    this.schedules = const [],
  });

  final String id;
  final String code;
  final String name;
  final String description;
  final String colour;
  final int durationMinutes;
  final double fareLower;
  final double fareUpper;
  final List<String> stopIds;

  /// Filled in by GET /routes/:id only.
  final List<Stop> stops;
  final List<Schedule> schedules;

  double fareFor(String deck) => deck == 'upper' ? fareUpper : fareLower;

  factory BusRoute.fromJson(Map<String, dynamic> json) => BusRoute(
        id: json['id'] as String,
        code: json['code'] as String? ?? '',
        name: json['name'] as String? ?? '',
        description: json['description'] as String? ?? '',
        colour: json['colour'] as String? ?? '#C62828',
        durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 0,
        fareLower: (json['fareLower'] as num?)?.toDouble() ?? 0,
        fareUpper: (json['fareUpper'] as num?)?.toDouble() ?? 0,
        stopIds: List<String>.from(json['stopIds'] as List? ?? const []),
        stops: (json['stops'] as List? ?? const [])
            .map((e) => Stop.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        schedules: (json['schedules'] as List? ?? const [])
            .map((e) => Schedule.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'code': code,
        'name': name,
        'description': description,
        'colour': colour,
        'durationMinutes': durationMinutes,
        'fareLower': fareLower,
        'fareUpper': fareUpper,
        'stopIds': stopIds,
        'stops': stops.map((s) => s.toJson()).toList(),
        'schedules': schedules.map((s) => s.toJson()).toList(),
      };
}
