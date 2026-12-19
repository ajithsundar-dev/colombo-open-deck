import 'package:colombo_open_deck/core/colombo_time.dart';
import 'package:colombo_open_deck/models/booking.dart';
import 'package:colombo_open_deck/models/bus_route.dart';
import 'package:colombo_open_deck/models/schedule.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BusRoute', () {
    test('parses API JSON including nested stops and schedules', () {
      final route = BusRoute.fromJson({
        'id': 'heritage-loop',
        'code': 'HL',
        'name': 'Fort & Pettah Heritage Loop',
        'colour': '#C62828',
        'durationMinutes': 90,
        'fareLower': 1500,
        'fareUpper': 2500,
        'stopIds': ['a', 'b'],
        'stops': [
          {'id': 'a', 'name': 'A', 'category': 'park', 'story': 's', 'lat': 6.9, 'lng': 79.8},
        ],
        'schedules': [
          {
            'id': 's1',
            'routeId': 'heritage-loop',
            'departureTime': '08:30',
            'days': ['mon'],
            'busNumber': 'COD-01',
            'upperSeats': 30,
            'lowerSeats': 24,
          },
        ],
      });
      expect(route.fareFor('upper'), 2500);
      expect(route.fareFor('lower'), 1500);
      expect(route.stops.single.name, 'A');
      expect(route.schedules.single.departureTime, '08:30');
      expect(BusRoute.fromJson(route.toJson()).stopIds, ['a', 'b']);
    });
  });

  group('Schedule', () {
    test('runsOn checks the weekday', () {
      const s = Schedule(
        id: 's',
        routeId: 'r',
        departureTime: '17:45',
        days: ['fri', 'sat', 'sun'],
        busNumber: 'B',
        upperSeats: 30,
        lowerSeats: 24,
      );
      expect(s.runsOn(DateTime(2026, 12, 18)), isTrue); // Friday
      expect(s.runsOn(DateTime(2026, 12, 15)), isFalse); // Tuesday
      expect(s.seatsFor('lower'), 24);
    });
  });

  group('Booking', () {
    Booking sample({String id = 'abc', String? ticket = 'COD-1A2B3C4D'}) => Booking.fromJson({
      'id': id,
      'scheduleId': 'hl-0830',
      'routeId': 'heritage-loop',
      'routeName': 'Heritage',
      'routeCode': 'HL',
      'travelDate': '2026-12-20',
      'departureTime': '08:30',
      'deck': 'upper',
      'passengers': 2,
      'seats': ['U1', 'U2'],
      'contactName': 'Ajith',
      'contactPhone': '+94771234567',
      'totalFare': 5000,
      'ticketCode': ticket,
    });

    test('QR payload contains the ticket details for offline checking', () {
      expect(sample().qrPayload, 'COD|COD-1A2B3C4D|HL|2026-12-20|08:30|upper|U1,U2|2');
    });

    test('local bookings are detected by id prefix and have a pending QR', () {
      final local = sample(id: 'local-123', ticket: null);
      expect(local.isLocal, isTrue);
      expect(local.qrPayload, contains('PENDING'));
    });

    test('round-trips through JSON with sync state', () {
      final failed = sample().copyWith(syncState: BookingSyncState.failed, syncError: 'Seat taken');
      final again = Booking.fromJson(failed.toJson());
      expect(again.syncState, BookingSyncState.failed);
      expect(again.syncError, 'Seat taken');
      expect(again.toRequestJson().containsKey('ticketCode'), isFalse);
    });
  });

  group('ColomboTime', () {
    test('formats and combines dates', () {
      expect(ColomboTime.combine('2026-12-20', '17:45'), DateTime(2026, 12, 20, 17, 45));
      expect(ColomboTime.prettyTime('17:45'), '5:45 PM');
      expect(ColomboTime.weekdayKey(DateTime(2026, 12, 20)), 'sun');
      expect(ColomboTime.countdown(const Duration(hours: 1, minutes: 5)), '1h 05m');
      expect(ColomboTime.countdown(const Duration(minutes: 3, seconds: 7)), '3m 07s');
    });
  });
}
