// Layer:   Model
// Purpose: Taken and free seats for a departure on a date.

class SeatAvailability {
  const SeatAvailability({
    required this.scheduleId,
    required this.date,
    required this.upperSeats,
    required this.lowerSeats,
    required this.takenSeats,
  });

  final String scheduleId;
  final String date;
  final int upperSeats;
  final int lowerSeats;
  final Set<String> takenSeats;

  factory SeatAvailability.fromJson(Map<String, dynamic> json) => SeatAvailability(
        scheduleId: json['scheduleId'] as String,
        date: json['date'] as String,
        upperSeats: (json['upperSeats'] as num).toInt(),
        lowerSeats: (json['lowerSeats'] as num).toInt(),
        takenSeats: Set<String>.from(json['takenSeats'] as List? ?? const []),
      );
}
