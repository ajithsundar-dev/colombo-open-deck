// Layer:   Core
// Purpose: App-wide constants such as the API address and timeouts.

/// App wide constants.
///
/// The app talks to the live API on Vercel by default. To use a backend running on your PC
/// from the Android emulator instead (10.0.2.2 is the PC as seen from the emulator):
///   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api/v1
/// It can also be changed at runtime from Profile > Server address (saved in Hive).
class AppConfig {
  AppConfig._();

  static const appName = 'Colombo Open Deck';

  static const liveApiBaseUrl = 'https://colombo-open-deck.vercel.app/api/v1';
  static const localEmulatorApiBaseUrl = 'http://10.0.2.2:3000/api/v1';

  static const defaultApiBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: liveApiBaseUrl);

  static const connectTimeout = Duration(seconds: 10);
  static const receiveTimeout = Duration(seconds: 15);

  /// Prefix for ids created on the device before the server has assigned one.
  static const localIdPrefix = 'local-';
}
