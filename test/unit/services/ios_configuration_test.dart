import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final swift = File('ios/Runner/AppDelegate.swift').readAsStringSync();
  final plist = File('ios/Runner/Info.plist').readAsStringSync();
  final project = File(
    'ios/Runner.xcodeproj/project.pbxproj',
  ).readAsStringSync();

  test(
    'iOS channels and plugin registration are wired to the implicit engine',
    () {
      expect(swift, contains('FlutterImplicitEngineDelegate'));
      expect(
        swift,
        contains(
          'GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)',
        ),
      );
      for (final channel in ['exam_screen_guard', 'pdf', 'downloads']) {
        expect(swift, contains('org.educateyounggirls.omundu/$channel'));
      }
      expect(plist, contains(r'$(PRODUCT_MODULE_NAME).SceneDelegate'));
      expect(swift, isNot(contains('addSublayer')));
    },
  );

  test(
    'sync task identifiers match in Dart, Swift and the allowed plist list',
    () {
      const identifier = 'org.educateyounggirls.omundu.offline-sync';
      expect(swift, contains(identifier));
      expect(plist, contains(identifier));
      expect(plist, contains('BGTaskSchedulerPermittedIdentifiers'));
      final dart = File(
        'lib/services/background_sync_service_io.dart',
      ).readAsStringSync();
      expect(dart, contains(identifier));
      expect(swift, contains('WorkmanagerPlugin.setPluginRegistrantCallback'));
    },
  );

  test('all project configurations support the Firebase iOS 15 minimum', () {
    expect(
      'IPHONEOS_DEPLOYMENT_TARGET = 15.0;'.allMatches(project),
      hasLength(3),
    );
    expect(project, isNot(contains('IPHONEOS_DEPLOYMENT_TARGET = 13.0;')));
    expect(
      File('ios/Podfile').readAsStringSync(),
      contains("platform :ios, '15.0'"),
    );
    expect(
      File('ios/Flutter/AppFrameworkInfo.plist').readAsStringSync(),
      contains('<string>15.0</string>'),
    );
  });

  test(
    'push, photo permission, Keychain and privacy resources are included',
    () {
      expect(plist, contains('NSPhotoLibraryUsageDescription'));
      expect(plist, contains('NSFaceIDUsageDescription'));
      expect(project, contains('PrivacyInfo.xcprivacy in Resources'));
      expect(
        'CODE_SIGN_ENTITLEMENTS = Runner/Runner.entitlements;'.allMatches(
          project,
        ),
        hasLength(3),
      );
      final entitlements = File(
        'ios/Runner/Runner.entitlements',
      ).readAsStringSync();
      expect(entitlements, contains('<key>aps-environment</key>'));
      expect(entitlements, contains('<string>development</string>'));
      expect(entitlements, isNot(contains('keychain-access-groups')));
    },
  );

  test('iOS declares linked picker APIs and uses foreground-only location', () {
    for (final key in [
      'NSCameraUsageDescription',
      'NSMicrophoneUsageDescription',
      'NSLocationWhenInUseUsageDescription',
    ]) {
      expect(
        plist,
        matches(RegExp('<key>$key</key>\\s*<string>[^<]+</string>')),
      );
    }
    expect(
      plist,
      isNot(contains('NSLocationAlwaysAndWhenInUseUsageDescription')),
    );
    expect(
      File('ios/Podfile').readAsStringSync(),
      contains('BYPASS_PERMISSION_LOCATION_ALWAYS=1'),
    );
    expect(
      File('pubspec.yaml').readAsStringSync(),
      contains('enable-swift-package-manager: false'),
    );
  });
}
