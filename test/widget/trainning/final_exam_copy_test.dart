import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/features/trainning/ui/final_exam_copy.dart';
import 'package:mentor_her/repositories/training_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpLocalized(WidgetTester tester, Locale locale) async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();

    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: const [Locale('en'), Locale('fr')],
        path: 'assets/translations',
        fallbackLocale: const Locale('en'),
        startLocale: locale,
        child: const _FinalExamCopyTestApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('final exam copy resolves French strings', (tester) async {
    await pumpLocalized(tester, const Locale('fr'));

    expect(find.textContaining('training.final_exam'), findsNothing);
    expect(find.text('Verrouillé'), findsOneWidget);
    expect(
      find.textContaining('20 % effectués, 65 % requis'),
      findsOneWidget,
    );
  });
}

class _FinalExamCopyTestApp extends StatelessWidget {
  const _FinalExamCopyTestApp();

  @override
  Widget build(BuildContext context) => MaterialApp(
        localizationsDelegates: context.localizationDelegates,
        supportedLocales: context.supportedLocales,
        locale: context.locale,
        home: Builder(
          builder: (context) {
            final hint = finalExamUnlockHint(
              context,
              unlock: const FinalQuizUnlockResult(
                canUnlock: false,
                unlockReason: null,
                globalProgressPercent: 20,
                minRequired: 65,
                allSectionQuizzesPassed: true,
              ),
              courseCompleted: false,
            );
            final badge = finalExamBadgeLabel(
              context,
              courseCompleted: false,
              canUnlock: false,
            );

            return Scaffold(
              body: Column(
                children: [
                  Text(badge, key: const Key('badge')),
                  Text(hint, key: const Key('hint')),
                ],
              ),
            );
          },
        ),
      );
}
