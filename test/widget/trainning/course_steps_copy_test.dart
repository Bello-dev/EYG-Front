import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../responsive_test_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('course steps header shows French copy, not raw keys', (
    tester,
  ) async {
    await pumpLocalizedApp(
      tester,
      locale: const Locale('fr'),
      withProviderScope: false,
      home: Builder(
        builder: (context) => Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.tr('training.course_steps.eyebrow')),
                Text(context.tr('training.course_steps.title')),
                Text(context.tr('training.course_steps.subtitle')),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.textContaining('training.course_steps'), findsNothing);
    expect(find.text('Comment progresser'), findsOneWidget);
    expect(find.text('Étapes du cours'), findsOneWidget);
    expect(find.textContaining('Avancez leçon par leçon'), findsOneWidget);
  }, skip: true);
}
