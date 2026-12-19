import 'package:colombo_open_deck/core/exceptions.dart';
import 'package:colombo_open_deck/services/api/api_client.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final options = RequestOptions(path: '/bookings');

  DioException response(int status, Object? body) => DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response(requestOptions: options, statusCode: status, data: body),
  );

  test('connection errors become NetworkException', () {
    final e = ApiClient.mapDioError(DioException(requestOptions: options, type: DioExceptionType.connectionError));
    expect(e, isA<NetworkException>());
  });

  test('timeouts become NetworkException with a timeout message', () {
    final e = ApiClient.mapDioError(DioException(requestOptions: options, type: DioExceptionType.receiveTimeout));
    expect(e, isA<NetworkException>());
    expect(e.message, contains('too long'));
  });

  test('422 keeps the server message and field errors', () {
    final e = ApiClient.mapDioError(
      response(422, {
        'error': {
          'code': 'VALIDATION_FAILED',
          'message': 'Some fields are invalid',
          'details': {'seats': 'Pick one seat per passenger'},
        },
      }),
    ) as ApiException;
    expect(e.isValidation, isTrue);
    expect(e.fieldErrors['seats'], 'Pick one seat per passenger');
    expect(e.isPermanent, isTrue);
  });

  test('409 is a conflict', () {
    final e = ApiClient.mapDioError(
      response(409, {
        'error': {'code': 'CONFLICT', 'message': 'Seats already booked: U2'},
      }),
    ) as ApiException;
    expect(e.isConflict, isTrue);
    expect(e.message, 'Seats already booked: U2');
  });

  test('401 is retried later rather than dropped from the queue', () {
    final e = ApiClient.mapDioError(
      response(401, {
        'error': {'code': 'UNAUTHORIZED', 'message': 'Invalid auth token'},
      }),
    ) as ApiException;
    expect(e.isUnauthorized, isTrue);
    expect(e.isPermanent, isFalse);
  });

  test('500 hides server details and is retryable', () {
    final e = ApiClient.mapDioError(response(500, 'stack trace...')) as ApiException;
    expect(e.message, contains('server had a problem'));
    expect(e.isPermanent, isFalse);
  });
}
