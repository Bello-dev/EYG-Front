import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('course steps header shows French copy, not raw keys', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();

    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: const [Locale('en'), Locale('fr')],
        path: 'assets/translations',
        fallbackLocale: const Locale('en'),
        startLocale: const Locale('fr'),
        child: const _CourseStepsCopyTestApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('training.course_steps'), findsNothing);
    expect(find.text('Comment progresser'), findsOneWidget);
    expect(find.text('Étapes du cours'), findsOneWidget);
    expect(
      find.textContaining('Avancez leçon par leçon'),
      findsOneWidget,
    );
  });
}

class _CourseStepsCopyTestApp extends StatelessWidget {
  const _CourseStepsCopyTestApp();

  @override
  Widget build(BuildContext context) => MaterialApp(
        localizationsDelegates: context.localizationDelegates,
        supportedLocales: context.supportedLocales,
        locale: context.locale,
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
}
