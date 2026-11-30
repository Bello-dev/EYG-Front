import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../../integration_test/support/ci_safety.dart';

void main() {
  test(
    'native smoke test accepts only its dedicated offline CI configuration',
    () {
      bool safe({
        bool ios = true,
        bool enabled = true,
        String flavor = 'dev',
        String api = 'http://127.0.0.1:9/api',
      }) => isSafeIosSmokeEnvironment(
        isIos: ios,
        enabled: enabled,
        flavor: flavor,
        apiBaseUrl: api,
      );
      expect(safe(), isTrue);
      expect(safe(ios: false), isFalse);
      expect(safe(enabled: false), isFalse);
      expect(safe(flavor: 'prod'), isFalse);
      for (final api in [
        'https://backend.educateyounggirls.org/api',
        'https://127.0.0.1:9/api',
        'http://localhost:9/api',
        'http://127.0.0.1:8000/api',
        'http://127.0.0.1:9/other',
        'not a URL',
      ]) {
        expect(safe(api: api), isFalse);
      }
    },
  );

  test('Codemagic workflows do not auto-trigger, publish or build Android', () {
    final config = File('codemagic.yaml').readAsStringSync();
    expect(config, contains('ios-simulator-validation:'));
    expect(config, contains('ios-simulator-preview:'));
    expect(config, isNot(contains('triggering:')));
    expect(config, isNot(contains('publishing:')));
    expect(config, isNot(contains('flutter build apk')));
    expect(config, isNot(contains('flutter build appbundle')));
    expect(config, isNot(contains('ios_signing:')));
    expect(config, contains('test_report: test-results/flutter.json'));
  });

  test('App Preview exposes a checked iOS simulator app artifact', () {
    final config = File('codemagic.yaml').readAsStringSync();
    final preview = config.split('  ios-simulator-preview:').last;
    expect(preview, contains('flutter build ios --simulator'));
    expect(preview, contains('Verify the App Preview artifact'));
    expect(preview, contains('CFBundleSupportedPlatforms:0'));
    expect(preview, contains('iPhoneSimulator'));
    expect(preview, contains('- build/ios/iphonesimulator/Runner.app'));
    expect(preview, contains('- test-results/**'));
  });
}
