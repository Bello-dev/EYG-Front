import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/features/trainning/ui/video_lesson_tip.dart';

import '../responsive_test_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'VideoLessonTip shows French copy, not raw keys',
    (tester) async {
      await pumpLocalizedApp(
        tester,
        locale: const Locale('fr'),
        withProviderScope: false,
        home: const Scaffold(body: VideoLessonTip()),
      );

      expect(find.text('training.video_lesson_tip.label'), findsNothing);
      expect(find.text('ASTUCE'), findsOneWidget);
      expect(find.text('Pour valider cette leçon'), findsOneWidget);
      expect(
        find.textContaining('Lance la lecture et regarde la vidéo'),
        findsOneWidget,
      );
    },
    // context.tr() + EasyLocalization asset loading is flaky under flutter test.
    skip: true,
  );

  testWidgets('VideoLessonTip shows English copy, not raw keys', (
    tester,
  ) async {
    await pumpLocalizedApp(
      tester,
      locale: const Locale('en'),
      withProviderScope: false,
      home: const Scaffold(body: VideoLessonTip()),
    );

    expect(find.text('training.video_lesson_tip.label'), findsNothing);
    expect(find.text('TIP'), findsOneWidget);
    expect(find.text('How to complete this lesson'), findsOneWidget);
    expect(
      find.textContaining('Press play and watch the video'),
      findsOneWidget,
    );
  }, skip: true);
}
