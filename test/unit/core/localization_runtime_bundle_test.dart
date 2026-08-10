import 'dart:convert';

import 'package:easy_localization/src/translations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Verifies the same asset files Flutter loads at runtime (rootBundle),
  /// not only the raw files on disk read by the localization key test.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const requiredKeys = <String>[
    'training.course_steps.eyebrow',
    'training.course_steps.title',
    'training.course_steps.subtitle',
    'training.course_steps.quiz_locked_snackbar',
    'training.final_exam.title',
    'training.final_exam.badge_locked',
    'training.final_exam.flow.congrats_title',
    'training.final_exam.flow.start_exam',
    'training.final_exam.flow.timeout_title',
    'training.video_lesson_tip.label',
  ];

  for (final locale in ['fr', 'en']) {
    test('rootBundle $locale.json resolves nested training keys', () async {
      final raw = await rootBundle.loadString(
        'assets/translations/$locale.json',
      );
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final translations = Translations(map);

      final missing = <String>[];
      for (final key in requiredKeys) {
        final value = translations.get(key);
        if (value == null || value.isEmpty) {
          missing.add(key);
        }
      }

      expect(
        missing,
        isEmpty,
        reason:
            'Missing in bundled assets/translations/$locale.json: '
            '${missing.join(', ')}. '
            'Stop the app and run `flutter run` again — hot reload does not '
            'refresh translation JSON.',
      );
    });
  }
}
