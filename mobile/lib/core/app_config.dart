/// App wide constants. The API URL can be overridden at build time:
///   flutter run --dart-define=API_BASE_URL=https://your-api.onrender.com/api/v1
/// and changed at runtime from Profile > Server address (saved in Hive).
class AppConfig {
  AppConfig._();

  static const appName = 'Colombo Open Deck';

  /// 10.0.2.2 is the host machine as seen from the Android emulator.
  static const defaultApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:3000/api/v1',
  );

  static const connectTimeout = Duration(seconds: 10);
  static const receiveTimeout = Duration(seconds: 15);

  /// Prefix for ids created on the device before the server has assigned one.
  static const localIdPrefix = 'local-';
}
