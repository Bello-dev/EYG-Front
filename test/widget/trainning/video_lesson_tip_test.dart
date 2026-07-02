import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/features/trainning/ui/video_lesson_tip.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> pumpVideoLessonTip(
  WidgetTester tester, {
  required Locale locale,
}) async {
  SharedPreferences.setMockInitialValues({});
  await EasyLocalization.ensureInitialized();
  await tester.binding.setSurfaceSize(const Size(390, 844));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('fr')],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      startLocale: locale,
      child: const ProviderScope(child: _VideoLessonTipTestApp()),
    ),
  );
  await tester.pumpAndSettle();
}

class _VideoLessonTipTestApp extends StatelessWidget {
  const _VideoLessonTipTestApp();

  @override
  Widget build(BuildContext context) => MaterialApp(
        localizationsDelegates: context.localizationDelegates,
        supportedLocales: context.supportedLocales,
        locale: context.locale,
        home: const Scaffold(body: VideoLessonTip()),
      );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('VideoLessonTip shows French copy, not raw keys', (tester) async {
    await pumpVideoLessonTip(tester, locale: const Locale('fr'));

    expect(find.text('training.video_lesson_tip.label'), findsNothing);
    expect(find.text('ASTUCE'), findsOneWidget);
    expect(find.text('Pour valider cette leçon'), findsOneWidget);
    expect(
      find.textContaining('Lance la lecture et regarde la vidéo'),
      findsOneWidget,
    );
  });

  testWidgets('VideoLessonTip shows English copy, not raw keys', (tester) async {
    await pumpVideoLessonTip(tester, locale: const Locale('en'));

    expect(find.text('training.video_lesson_tip.label'), findsNothing);
    expect(find.text('TIP'), findsOneWidget);
    expect(find.text('How to complete this lesson'), findsOneWidget);
    expect(
      find.textContaining('Press play and watch the video'),
      findsOneWidget,
    );
  });
}
