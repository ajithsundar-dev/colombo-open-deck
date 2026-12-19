// Layer:   Service (API)
// Purpose: Dio HTTP client: base URL, auth header, and mapping failures to AppException.

import 'package:dio/dio.dart';

import '../../core/app_config.dart';
import '../../core/exceptions.dart';

typedef TokenProvider = Future<String?> Function();

/// Thin wrapper over Dio: base URL, timeouts, Firebase ID token header,
/// and conversion of every failure into an [AppException].
class ApiClient {
  ApiClient({required String baseUrl, required TokenProvider tokenProvider, Dio? dio}) : _dio = dio ?? Dio() {
    _dio.options
      ..baseUrl = baseUrl
      ..connectTimeout = AppConfig.connectTimeout
      ..receiveTimeout = AppConfig.receiveTimeout
      ..contentType = Headers.jsonContentType;

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await tokenProvider();
          if (token != null) options.headers['Authorization'] = 'Bearer $token';
          handler.next(options);
        },
      ),
    );
  }

  final Dio _dio;

  String get baseUrl => _dio.options.baseUrl;
  set baseUrl(String value) => _dio.options.baseUrl = value;

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _send(() => _dio.get(path, queryParameters: query));

  Future<dynamic> post(String path, Map<String, dynamic> body) => _send(() => _dio.post(path, data: body));

  Future<dynamic> put(String path, Map<String, dynamic> body) => _send(() => _dio.put(path, data: body));

  Future<void> delete(String path) => _send(() => _dio.delete(path));

  Future<dynamic> _send(Future<Response<dynamic>> Function() request) async {
    try {
      final response = await request();
      return response.data;
    } on DioException catch (e) {
      throw mapDioError(e);
    } catch (_) {
      throw const UnknownException();
    }
  }

  /// Public so it can be unit tested.
  static AppException mapDioError(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const NetworkException('The server is taking too long to respond. Please try again.');
      case DioExceptionType.connectionError:
        return const NetworkException();
      case DioExceptionType.badCertificate:
        return const NetworkException('Secure connection to the server failed.');
      case DioExceptionType.cancel:
        return const UnknownException('Request cancelled.');
      case DioExceptionType.badResponse:
        return _fromResponse(e.response);
      case DioExceptionType.unknown:
        return e.error is Exception && e.response == null ? const NetworkException() : const UnknownException();
    }
  }

  static AppException _fromResponse(Response<dynamic>? response) {
    final status = response?.statusCode ?? 0;
    final data = response?.data;
    final error = data is Map && data['error'] is Map ? Map<String, dynamic>.from(data['error'] as Map) : null;

    final fieldErrors = <String, String>{};
    final details = error?['details'];
    if (details is Map) {
      details.forEach((k, v) {
        if (v is String) fieldErrors[k.toString()] = v;
      });
    }

    final fallback = switch (status) {
      401 => 'Your session has expired. Please sign in again.',
      403 => 'You are not allowed to do that.',
      404 => 'We could not find that. It may have been removed.',
      409 => 'That conflicts with another booking.',
      >= 500 => 'The server had a problem. Please try again shortly.',
      _ => 'Request failed ($status).',
    };

    return ApiException(
      status >= 500 ? fallback : (error?['message'] as String? ?? fallback),
      statusCode: status,
      code: error?['code'] as String?,
      fieldErrors: fieldErrors,
    );
  }
}
