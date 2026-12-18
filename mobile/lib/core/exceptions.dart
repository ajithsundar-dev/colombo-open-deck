// Layer:   Core
// Purpose: Typed errors (network, API, auth) shown to the user.

/// Errors the UI knows how to show. Repositories convert Dio/Firebase errors into these.
sealed class AppException implements Exception {
  const AppException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// No connection, DNS failure, timeout. The action can usually be retried or queued.
class NetworkException extends AppException {
  const NetworkException([super.message = 'You appear to be offline. Check your connection and try again.']);
}

/// The server answered with an error status.
class ApiException extends AppException {
  const ApiException(
    super.message, {
    required this.statusCode,
    this.code,
    this.fieldErrors = const {},
  });

  final int statusCode;
  final String? code;

  /// Per-field validation messages from a 422 response.
  final Map<String, String> fieldErrors;

  bool get isConflict => statusCode == 409;
  bool get isValidation => statusCode == 422;
  bool get isUnauthorized => statusCode == 401;
  bool get isNotFound => statusCode == 404;

  /// 4xx errors will fail again if retried, so queued operations are dropped.
  /// 401 is excluded: at app start the Firebase session may not be restored yet, so we retry later.
  bool get isPermanent =>
      statusCode >= 400 && statusCode < 500 && !const {401, 408, 429}.contains(statusCode);
}

class AuthException extends AppException {
  const AuthException(super.message);
}

/// Anything unexpected (bad JSON, bugs). Shown with a generic message.
class UnknownException extends AppException {
  const UnknownException([super.message = 'Something went wrong. Please try again.']);
}
