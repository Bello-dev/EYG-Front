import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omundu/firebase_options.dart';

void main() {
  final plist = File('ios/Runner/GoogleService-Info.plist').readAsStringSync();
  String value(String key) => RegExp(
    '<key>${RegExp.escape(key)}</key>\\s*<string>([^<]+)</string>',
  ).firstMatch(plist)!.group(1)!;

  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('iOS selects options matching every identifier in the native plist', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final options = DefaultFirebaseOptions.currentPlatform;
    expect(options, same(DefaultFirebaseOptions.ios));
    expect(options.apiKey, value('API_KEY'));
    expect(options.appId, value('GOOGLE_APP_ID'));
    expect(options.messagingSenderId, value('GCM_SENDER_ID'));
    expect(options.projectId, value('PROJECT_ID'));
    expect(options.storageBucket, value('STORAGE_BUCKET'));
    expect(options.iosBundleId, value('BUNDLE_ID'));
    expect(options.iosBundleId, 'org.educateyounggirls.omundu');
  });

  test(
    'Android stays configured with its existing app in the same project',
    () {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final options = DefaultFirebaseOptions.currentPlatform;
      expect(options, same(DefaultFirebaseOptions.android));
      expect(options.appId, '1:116701385279:android:188323e8af507f4f6f9e8a');
      expect(options.projectId, value('PROJECT_ID'));
      expect(options.messagingSenderId, value('GCM_SENDER_ID'));
      expect(options.appId, isNot(DefaultFirebaseOptions.ios.appId));
    },
  );

  test('FlutterFire metadata matches the native iOS resource', () {
    final config = jsonDecode(File('firebase.json').readAsStringSync()) as Map;
    final platforms = config['flutter']['platforms'] as Map;
    final ios = platforms['ios']['default'] as Map;
    expect(ios['projectId'], value('PROJECT_ID'));
    expect(ios['appId'], value('GOOGLE_APP_ID'));
    expect(ios['fileOutput'], 'ios/Runner/GoogleService-Info.plist');
    expect(
      platforms['dart']['lib/firebase_options.dart']['configurations']['ios'],
      value('GOOGLE_APP_ID'),
    );
    final project = File(
      'ios/Runner.xcodeproj/project.pbxproj',
    ).readAsStringSync();
    expect(project, contains('GoogleService-Info.plist in Resources'));
    expect(project, contains('path = "GoogleService-Info.plist";'));
  });
}
