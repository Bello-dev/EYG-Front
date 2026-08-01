import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pump a widget under EasyLocalization without relying on
/// `context.localizationDelegates` (that pattern often yields an empty tree
/// in widget tests before assets finish loading).
Future<void> pumpLocalizedApp(
  WidgetTester tester, {
  required Widget home,
  Locale locale = const Locale('en'),
  Size size = const Size(390, 844),
  bool withProviderScope = true,
}) async {
  SharedPreferences.setMockInitialValues({});
  await EasyLocalization.ensureInitialized();
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));

  Widget app = MaterialApp(locale: locale, home: home);
  if (withProviderScope) {
    app = ProviderScope(child: app);
  }

  await tester.pumpWidget(
    EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('fr')],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      startLocale: locale,
      child: app,
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 200));
}

Future<void> pumpResponsiveScreen(
  WidgetTester tester, {
  required Size size,
  required Widget child,
  Locale locale = const Locale('en'),
}) => pumpLocalizedApp(
  tester,
  home: child,
  locale: locale,
  size: size,
  withProviderScope: true,
);

void expectNoFlutterException(WidgetTester tester) {
  final exception = tester.takeException();
  if (exception is FlutterError) {
    debugPrint(exception.toStringDeep());
  } else if (exception != null) {
    debugPrint(exception.toString());
  }
  expect(exception, isNull);
}
