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

  test(
    'Codemagic release is manual, iOS-only and never publishes to App Store',
    () {
      final config = File('codemagic.yaml').readAsStringSync();
      expect(config, contains('ios-simulator-validation:'));
      expect(config, contains('ios-simulator-preview:'));
      expect(config, contains('ios-testflight-upload:'));
      expect(config, isNot(contains('triggering:')));
      expect(config, isNot(contains('flutter build apk')));
      expect(config, isNot(contains('flutter build appbundle')));
      final release = config.split('  ios-testflight-upload:').last;
      expect(release, contains('app_store_connect: omundu_iosX'));
      expect(release, contains('distribution_type: app_store'));
      expect(
        release,
        contains('bundle_identifier: org.educateyounggirls.omundu'),
      );
      expect(release, contains('xcode-project use-profiles'));
      expect(
        release,
        contains(r'--export-options-plist="$HOME/export_options.plist"'),
      );
      expect(release, contains('--build-name=1.0'));
      expect(release, contains(r'--build-number="$BUILD_NUMBER"'));
      expect(release, contains('publishing:'));
      expect(release, contains('auth: integration'));
      expect(release, isNot(contains('submit_to_testflight: true')));
      expect(release, isNot(contains('submit_to_app_store: true')));
      expect(config, contains('test_report: test-results/flutter.json'));
    },
  );

  test('App Preview exposes a checked iOS simulator app artifact', () {
    final config = File('codemagic.yaml').readAsStringSync();
    final preview = config.split('  ios-simulator-preview:').last;
    final validation = config
        .split('  ios-simulator-validation:')
        .last
        .split('  ios-simulator-preview:')
        .first;
    expect(preview, contains('flutter build ios --simulator'));
    expect(preview, isNot(contains('--no-codesign')));
    expect(preview, contains('--dart-define=FLAVOR=prod'));
    expect(
      preview,
      contains(
        r'API_BASE_URL=${IOS_PREVIEW_API_BASE_URL:-https://backend.educateyounggirls.org/api}',
      ),
    );
    expect(preview, contains('Verify the App Preview artifact'));
    expect(preview, isNot(contains('run_ios_smoke.sh')));
    expect(validation, contains('bash tool/ci/run_ios_smoke.sh'));
    expect(preview, contains('CFBundleSupportedPlatforms:0'));
    expect(preview, contains('iPhoneSimulator'));
    expect(preview, contains('- build/ios/iphonesimulator/Runner.app'));
    expect(preview, contains('- test-results/**'));
  });
}
