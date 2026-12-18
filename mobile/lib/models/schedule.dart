// Layer:   Model
// Purpose: One departure in the timetable.

import '../core/colombo_time.dart';

/// One departure in the timetable, e.g. the 08:30 Heritage Loop that runs every day.
class Schedule {
  const Schedule({
    required this.id,
    required this.routeId,
    required this.departureTime,
    required this.days,
    required this.busNumber,
    required this.upperSeats,
    required this.lowerSeats,
  });

  final String id;
  final String routeId;
  final String departureTime; // HH:mm
  final List<String> days; // mon..sun
  final String busNumber;
  final int upperSeats;
  final int lowerSeats;

  bool runsOn(DateTime date) => days.contains(ColomboTime.weekdayKey(date));

  int seatsFor(String deck) => deck == 'upper' ? upperSeats : lowerSeats;

  factory Schedule.fromJson(Map<String, dynamic> json) => Schedule(
        id: json['id'] as String,
        routeId: json['routeId'] as String? ?? '',
        departureTime: json['departureTime'] as String? ?? '00:00',
        days: List<String>.from(json['days'] as List? ?? const []),
        busNumber: json['busNumber'] as String? ?? '',
        upperSeats: (json['upperSeats'] as num?)?.toInt() ?? 0,
        lowerSeats: (json['lowerSeats'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'routeId': routeId,
        'departureTime': departureTime,
        'days': days,
        'busNumber': busNumber,
        'upperSeats': upperSeats,
        'lowerSeats': lowerSeats,
      };
}
