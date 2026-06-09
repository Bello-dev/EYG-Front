/// Environment Configuration
///
/// Manages environment-specific settings (dev, staging, production).
/// Usage: Pass --dart-define=FLAVOR=dev|staging|prod at build time.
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

  /// API base URL per environment
  static String get apiBaseUrl {
    switch (flavor) {
      case 'prod':
        return 'https://backend.educateyounggirls.org/api';
      case 'staging':
        return 'https://backend.educateyounggirls.org/api';
      case 'dev':
      default:
        return 'https://backend.educateyounggirls.org/api';
    }
  }

  /// Whether to enable verbose logging
  static bool get enableLogging => !isProd;

  /// Whether to enable performance monitoring
  static bool get enablePerformanceMonitoring => isProd || isStaging;

  /// Connection timeout in seconds
  static int get connectionTimeout => isProd ? 15 : 30;

  /// Receive timeout in seconds
  static int get receiveTimeout => isProd ? 15 : 30;
}
