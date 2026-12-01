import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:omundu/core/config/env_config.dart';
import 'package:omundu/core/database/app_database.dart';
import 'package:omundu/core/firebase/firebase_app_init.dart';
import 'package:omundu/features/auth/view/login_view.dart';
import 'package:omundu/features/onboarding/view/onboarding_view.dart';
import 'package:omundu/features/trainning/services/pdf_download_open.dart';
import 'package:omundu/main.dart' as app;
import 'package:path_provider/path_provider.dart';

import 'support/ci_safety.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('iOS starts and its native services work without a backend', (
    tester,
  ) async {
    // Fail before starting the app if this dedicated CI test is misconfigured.
    expect(
      isSafeIosSmokeEnvironment(
        isIos: Platform.isIOS,
        enabled: const bool.fromEnvironment('IOS_CI_SMOKE'),
        flavor: EnvConfig.flavor,
        apiBaseUrl: EnvConfig.apiBaseUrl,
      ),
      isTrue,
      reason:
          'Dedicated iOS CI flags and the offline loopback API are required.',
    );

    final frameworkErrors = FlutterError.onError;
    try {
      await app.startOmunduApp().timeout(const Duration(seconds: 120));
      final entry = find.byWidgetPredicate(
        (widget) => widget is LoginView || widget is OnboardingView,
      );
      for (var i = 0; i < 150 && entry.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(
        entry,
        findsOneWidget,
        reason: 'Startup must reach the public entry screen.',
      );
    } finally {
      FlutterError.onError = frameworkErrors;
    }
    await tester.pump(const Duration(milliseconds: 500));
    await binding.takeScreenshot('ios-startup');
    expect(
      await initializeFirebaseApp(),
      isTrue,
      reason: 'Real iOS Firebase plugin must initialize.',
    );

    const storage = FlutterSecureStorage(
      iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
    );
    const key = 'omundu_ci_smoke_key';
    try {
      await storage.write(key: key, value: 'native-keychain-ok');
      expect(await storage.read(key: key), 'native-keychain-ok');
    } finally {
      await storage.delete(key: key);
    }

    // A separate file, not the application database or an enrolled account.
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/omundu-ci-smoke.sqlite');
    var database = AppDatabase.forTesting(
      NativeDatabase.createInBackground(file),
    );
    try {
      await database.upsertCachedCourseDetail(
        CachedCourseDetailsCompanion.insert(
          courseId: 'ci-smoke',
          rawJson: '{"title":"Offline"}',
        ),
      );
      await database.close();
      database = AppDatabase.forTesting(
        NativeDatabase.createInBackground(file),
      );
      expect(
        (await database.getCachedCourseDetail('ci-smoke'))?.rawJson,
        '{"title":"Offline"}',
      );
    } finally {
      await database.close();
      if (file.existsSync()) await file.delete();
    }
    expect(
      await LocalAuthentication().getAvailableBiometrics(),
      isA<List<BiometricType>>(),
    );

    final pdf = File('${directory.path}/omundu-ci-smoke.pdf');
    await pdf.writeAsBytes(_minimalPdf());
    try {
      expect(
        await openLocalPdf(pdf.path),
        isTrue,
        reason: 'Native Quick Look must open the PDF.',
      );
      await tester.pump(const Duration(milliseconds: 600));
      await binding.takeScreenshot('ios-pdf-preview');
    } finally {
      if (pdf.existsSync()) await pdf.delete();
    }
    expect(tester.takeException(), isNull);
  });
}

List<int> _minimalPdf() {
  const content = 'BT /F1 18 Tf 30 100 Td (Omundu iOS test) Tj ET';
  final objects = [
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
    '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 300 180] /Resources << /Font << /F1 4 0 R >> >> /Contents 5 0 R >>',
    '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>',
    '<< /Length ${content.length} >>\nstream\n$content\nendstream',
  ];
  final output = StringBuffer('%PDF-1.4\n');
  final offsets = <int>[0];
  for (var i = 0; i < objects.length; i++) {
    offsets.add(output.length);
    output.write('${i + 1} 0 obj\n${objects[i]}\nendobj\n');
  }
  final xref = output.length;
  output.write('xref\n0 ${offsets.length}\n0000000000 65535 f \n');
  for (final offset in offsets.skip(1)) {
    output.write('${offset.toString().padLeft(10, '0')} 00000 n \n');
  }
  output.write(
    'trailer\n<< /Size ${offsets.length} /Root 1 0 R >>\nstartxref\n$xref\n%%EOF\n',
  );
  return ascii.encode(output.toString());
}
