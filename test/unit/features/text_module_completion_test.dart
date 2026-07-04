import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/features/trainning/ui/text_module/text_module_completion.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('TextModuleCompletionLogic', () {
    test('detects short content when scroll extent is zero', () {
      expect(TextModuleCompletionLogic.isShortContent(0), isTrue);
      expect(TextModuleCompletionLogic.isShortContent(120), isFalse);
    });

    test('detects bottom reached only for scrollable content', () {
      expect(
        TextModuleCompletionLogic.hasReachedBottom(
          pixels: 300,
          maxScrollExtent: 300,
        ),
        isTrue,
      );
      expect(
        TextModuleCompletionLogic.hasReachedBottom(
          pixels: 0,
          maxScrollExtent: 0,
        ),
        isFalse,
      );
    });

    test('computes remaining dwell seconds', () {
      expect(
        TextModuleCompletionLogic.remainingDwellSeconds(
          minimumDwellSeconds: 20,
          elapsedSeconds: 5,
        ),
        15,
      );
      expect(
        TextModuleCompletionLogic.remainingDwellSeconds(
          minimumDwellSeconds: 20,
          elapsedSeconds: 25,
        ),
        0,
      );
    });
  });

  testWidgets('TextModuleCompletionTracker completes when scrolled to bottom', (
    tester,
  ) async {
    final scrollController = ScrollController();
    addTearDown(scrollController.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 200,
            child: ListView(
              controller: scrollController,
              children: List.generate(
                30,
                (index) => SizedBox(height: 80, child: Text('Block $index')),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    var completed = false;
    final tracker = TextModuleCompletionTracker(
      scrollController: scrollController,
      minimumDwellSeconds: 20,
      elapsedSeconds: () => 25,
      onComplete: ({required scrollPercent, required timeSpentSeconds}) {
        completed = true;
        expect(scrollPercent, 100);
        expect(timeSpentSeconds, greaterThanOrEqualTo(20));
      },
    );
    tracker.attach();
    addTearDown(tracker.detach);

    scrollController.jumpTo(scrollController.position.maxScrollExtent);
    await tester.pump();

    expect(completed, isTrue);
  });

  testWidgets('TextReadingProgressBar renders clamped progress value', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: TextReadingProgressBar(progress: 0.42),
        ),
      ),
    );

    final progressIndicator = tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    expect(progressIndicator.value, 0.42);
  });
}
