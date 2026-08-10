/// Environment Configuration
///
/// Manages environment-specific settings.
///
/// Defaults target the deployed backend API so mobile/emulator builds do not
/// resolve `localhost` to the device itself. Local overrides are opt-in via
/// `--dart-define`.
abstract class EnvConfig {
  /// Current environment flavor
  static const String flavor = String.fromEnvironment(
    'FLAVOR',
    defaultValue: 'dev',
  );

  /// Whether we're in development mode
  static bool get isDev => flavor == 'dev';

  /// Whether we're in staging mode
  static bool get isStaging => flavor == 'staging';

  /// Whether we're in production mode
  static bool get isProd => flavor == 'prod';

  /// API base URL
  ///
  /// Defaults to the deployed API. Override locally for web e2e with:
  /// `--dart-define=API_BASE_URL=http://127.0.0.1:8000/api`
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://backend.educateyounggirls.org/api',
  );

  /// Expose the Flutter semantics tree on web (Playwright / browser automation).
  ///
  /// On for `FLAVOR=dev` by default. Also opt-in via:
  /// `--dart-define=ENABLE_WEB_SEMANTICS=true`
  static bool get enableWebSemantics =>
      isDev || const bool.fromEnvironment('ENABLE_WEB_SEMANTICS');

  /// Whether to enable verbose logging
  static bool get enableLogging => !isProd;

  /// Whether to enable performance monitoring
  static bool get enablePerformanceMonitoring => isProd || isStaging;

  /// Connection timeout in seconds
  static int get connectionTimeout => isProd ? 15 : 30;

  /// Receive timeout in seconds
  static int get receiveTimeout => isProd ? 15 : 30;
}
