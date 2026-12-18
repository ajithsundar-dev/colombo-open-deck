// Layer:   Service (API)
// Purpose: One method per REST endpoint, returning models.

import '../../models/booking.dart';
import '../../models/bus_route.dart';
import '../../models/review.dart';
import '../../models/schedule.dart';
import '../../models/seat_availability.dart';
import '../../models/stop.dart';
import 'api_client.dart';

/// One method per REST endpoint. Returns models; errors surface as AppException from [ApiClient].
class ApiService {
  ApiService(this.client);

  final ApiClient client;

  List<Map<String, dynamic>> _list(dynamic body) =>
      (body['data'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();

  Map<String, dynamic> _item(dynamic body) => Map<String, dynamic>.from(body['data'] as Map);

  // Routes, stops and schedules (read only in the app; written by admins via Postman)
  Future<List<BusRoute>> getRoutes({String? search}) async =>
      _list(await client.get('/routes', query: {if (search != null && search.isNotEmpty) 'search': search}))
          .map(BusRoute.fromJson)
          .toList();

  Future<BusRoute> getRoute(String id) async => BusRoute.fromJson(_item(await client.get('/routes/$id')));

  Future<List<Stop>> getStops() async => _list(await client.get('/stops')).map(Stop.fromJson).toList();

  Future<List<Schedule>> getSchedules({String? routeId}) async =>
      _list(await client.get('/schedules', query: {'routeId': ?routeId}))
          .map(Schedule.fromJson)
          .toList();

  Future<SeatAvailability> getAvailability(String scheduleId, String date) async =>
      SeatAvailability.fromJson(_item(await client.get('/schedules/$scheduleId/availability', query: {'date': date})));

  // Bookings
  Future<List<Booking>> getBookings() async => _list(await client.get('/bookings')).map(Booking.fromJson).toList();

  Future<Booking> createBooking(Map<String, dynamic> body) async =>
      Booking.fromJson(_item(await client.post('/bookings', body)));

  Future<Booking> updateBooking(String id, Map<String, dynamic> body) async =>
      Booking.fromJson(_item(await client.put('/bookings/$id', body)));

  Future<void> deleteBooking(String id) => client.delete('/bookings/$id');

  // Reviews and notes
  Future<(List<Review>, double?)> getReviews({String? stopId, bool mine = false}) async {
    final body = await client.get('/reviews', query: {
      'stopId': ?stopId,
      if (mine) 'mine': 'true',
    });
    final reviews = _list(body).map(Review.fromJson).toList();
    return (reviews, (body['averageRating'] as num?)?.toDouble());
  }

  Future<Review> createReview(Map<String, dynamic> body) async =>
      Review.fromJson(_item(await client.post('/reviews', body)));

  Future<Review> updateReview(String id, Map<String, dynamic> body) async =>
      Review.fromJson(_item(await client.put('/reviews/$id', body)));

  Future<void> deleteReview(String id) => client.delete('/reviews/$id');
}
