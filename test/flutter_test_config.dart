// ignore_for_file: implementation_imports

import 'dart:async';
import 'dart:convert';

import 'package:easy_localization/easy_localization.dart';
import 'package:easy_localization/src/localization.dart';
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Loads the English bundle before unit and widget tests call `tr()`.
///
/// Widget tests do not boot [EasyLocalization], so lookups otherwise warn
/// that keys are missing even though they exist in the asset files.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  EasyLocalization.logger.enableLevels = const [];
  final raw = await rootBundle.loadString('assets/translations/en.json');
  Localization.load(
    const Locale('en'),
    translations: Translations(jsonDecode(raw) as Map<String, dynamic>),
  );
  await testMain();
}
