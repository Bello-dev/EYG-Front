import 'dart:convert';
import 'dart:io';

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
  List<Override> overrides = const [],
}) async {
  SharedPreferences.setMockInitialValues({});
  await EasyLocalization.ensureInitialized();
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));

  Widget app = _LocalizedMaterialApp(home: home);
  if (withProviderScope) {
    app = ProviderScope(overrides: overrides, child: app);
  }

  await tester.pumpWidget(
    EasyLocalization(
      key: UniqueKey(),
      supportedLocales: const [Locale('en'), Locale('fr')],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      startLocale: locale,
      saveLocale: false,
      assetLoader: const _TestTranslationLoader(),
      child: app,
    ),
  );
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 300)),
  );
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pumpAndSettle();
}

class _TestTranslationLoader extends AssetLoader {
  const _TestTranslationLoader();

  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async {
    final source = File('$path/${locale.languageCode}.json').readAsStringSync();
    return jsonDecode(source) as Map<String, dynamic>;
  }
}

class _LocalizedMaterialApp extends StatelessWidget {
  const _LocalizedMaterialApp({required this.home});

  final Widget home;

  @override
  Widget build(BuildContext context) => MaterialApp(
    locale: context.locale,
    supportedLocales: context.supportedLocales,
    localizationsDelegates: context.localizationDelegates,
    home: home,
  );
}

Future<void> pumpResponsiveScreen(
  WidgetTester tester, {
  required Size size,
  required Widget child,
  Locale locale = const Locale('en'),
}) => pumpLocalizedApp(tester, home: child, locale: locale, size: size);

void expectNoFlutterException(WidgetTester tester) {
  final exception = tester.takeException();
  if (exception is FlutterError) {
    debugPrint(exception.toStringDeep());
  } else if (exception != null) {
    debugPrint(exception.toString());
  }
  expect(exception, isNull);
}
