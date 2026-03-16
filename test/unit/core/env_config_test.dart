import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/core/config/env_config.dart';

void main() {
  group('EnvConfig', () {
    // Note: These tests run with the default 'dev' flavor since
    // --dart-define=FLAVOR is not set during testing.

    test('default flavor is dev', () {
      expect(EnvConfig.flavor, 'dev');
    });

    test('isDev returns true for default', () {
      expect(EnvConfig.isDev, isTrue);
    });

    test('isStaging returns false for default', () {
      expect(EnvConfig.isStaging, isFalse);
    });

    test('isProd returns false for default', () {
      expect(EnvConfig.isProd, isFalse);
    });

    test('apiBaseUrl returns localhost for dev', () {
      expect(EnvConfig.apiBaseUrl, contains('localhost'));
      expect(EnvConfig.apiBaseUrl, contains('8000'));
    });

    test('apiBaseUrl starts with http', () {
      expect(EnvConfig.apiBaseUrl, startsWith('http'));
    });

    test('apiBaseUrl ends with /api', () {
      expect(EnvConfig.apiBaseUrl, endsWith('/api'));
    });

    test('enableLogging is true in dev', () {
      expect(EnvConfig.enableLogging, isTrue);
    });

    test('enablePerformanceMonitoring is false in dev', () {
      expect(EnvConfig.enablePerformanceMonitoring, isFalse);
    });

    test('connectionTimeout is 30 in dev', () {
      expect(EnvConfig.connectionTimeout, 30);
    });

    test('receiveTimeout is 30 in dev', () {
      expect(EnvConfig.receiveTimeout, 30);
    });

    test('connectionTimeout is a positive value', () {
      expect(EnvConfig.connectionTimeout, greaterThan(0));
    });

    test('receiveTimeout is a positive value', () {
      expect(EnvConfig.receiveTimeout, greaterThan(0));
    });
  });
}
