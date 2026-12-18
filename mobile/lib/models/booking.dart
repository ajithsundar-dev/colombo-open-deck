// Layer:   Model
// Purpose: A seat booking / ticket, including its offline sync state and QR payload.

import '../core/app_config.dart';
import '../core/colombo_time.dart';

/// Sync state of a booking stored on the device.
enum BookingSyncState { synced, pending, failed }

class Booking {
  const Booking({
    required this.id,
    required this.scheduleId,
    required this.routeId,
    required this.routeName,
    required this.routeCode,
    required this.travelDate,
    required this.departureTime,
    required this.deck,
    required this.passengers,
    required this.seats,
    required this.contactName,
    required this.contactPhone,
    required this.totalFare,
    this.busNumber = '',
    this.ticketCode,
    this.status = 'confirmed',
    this.syncState = BookingSyncState.synced,
    this.syncError,
    this.createdAt,
  });

  final String id;
  final String scheduleId;
  final String routeId;
  final String routeName;
  final String routeCode;
  final String travelDate; // YYYY-MM-DD
  final String departureTime; // HH:mm
  final String deck; // upper | lower
  final int passengers;
  final List<String> seats;
  final String contactName;
  final String contactPhone;
  final double totalFare;
  final String busNumber;

  /// Issued by the server. Null while a booking made offline is waiting to sync.
  final String? ticketCode;
  final String status;
  final BookingSyncState syncState;
  final String? syncError;
  final String? createdAt;

  bool get isLocal => id.startsWith(AppConfig.localIdPrefix);
  DateTime get departsAt => ColomboTime.combine(travelDate, departureTime);
  bool get isUpcoming => departsAt.isAfter(ColomboTime.now().subtract(const Duration(hours: 2)));

  /// Text encoded in the QR code. Contains everything a conductor needs, so it can be checked offline.
  String get qrPayload => 'COD|${ticketCode ?? 'PENDING'}|$routeCode|$travelDate|$departureTime|$deck|${seats.join(',')}|$passengers';

  /// Fields the API accepts for POST/PUT.
  Map<String, dynamic> toRequestJson() => {
        'scheduleId': scheduleId,
        'travelDate': travelDate,
        'deck': deck,
        'passengers': passengers,
        'seats': seats,
        'contactName': contactName,
        'contactPhone': contactPhone,
      };

  factory Booking.fromJson(Map<String, dynamic> json) => Booking(
        id: json['id'] as String,
        scheduleId: json['scheduleId'] as String? ?? '',
        routeId: json['routeId'] as String? ?? '',
        routeName: json['routeName'] as String? ?? '',
        routeCode: json['routeCode'] as String? ?? '',
        travelDate: json['travelDate'] as String,
        departureTime: json['departureTime'] as String? ?? '00:00',
        deck: json['deck'] as String? ?? 'upper',
        passengers: (json['passengers'] as num?)?.toInt() ?? 1,
        seats: List<String>.from(json['seats'] as List? ?? const []),
        contactName: json['contactName'] as String? ?? '',
        contactPhone: json['contactPhone'] as String? ?? '',
        totalFare: (json['totalFare'] as num?)?.toDouble() ?? 0,
        busNumber: json['busNumber'] as String? ?? '',
        ticketCode: json['ticketCode'] as String?,
        status: json['status'] as String? ?? 'confirmed',
        syncState: BookingSyncState.values.firstWhere(
          (s) => s.name == json['syncState'],
          orElse: () => BookingSyncState.synced,
        ),
        syncError: json['syncError'] as String?,
        createdAt: json['createdAt'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'routeId': routeId,
        'routeName': routeName,
        'routeCode': routeCode,
        'departureTime': departureTime,
        'totalFare': totalFare,
        'busNumber': busNumber,
        'ticketCode': ticketCode,
        'status': status,
        'syncState': syncState.name,
        'syncError': syncError,
        'createdAt': createdAt,
        ...toRequestJson(),
      };

  Booking copyWith({BookingSyncState? syncState, String? syncError, bool clearError = false}) =>
      Booking.fromJson({
        ...toJson(),
        'syncState': (syncState ?? this.syncState).name,
        'syncError': clearError ? null : (syncError ?? this.syncError),
      });
}
