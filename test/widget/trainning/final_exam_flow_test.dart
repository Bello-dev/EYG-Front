import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omundu/core/theme/app_colors.dart';
import 'package:omundu/features/trainning/model/training_models.dart';
import 'package:omundu/features/trainning/ui/final_exam/exam_sound_service.dart';
import 'package:omundu/features/trainning/ui/final_exam/final_exam_constants.dart';
import 'package:omundu/features/trainning/ui/final_exam/final_exam_onboarding.dart';
import 'package:omundu/features/trainning/ui/final_exam/final_exam_question_screen.dart';
import 'package:omundu/features/trainning/ui/primary_cta_bar.dart';

const _sampleQuestions = [
  QuizQuestionModel(
    id: 'q1',
    questionText: 'Question one?',
    optionA: 'Alpha answer',
    optionB: 'Beta answer',
    optionC: 'Gamma answer',
    optionD: 'Delta answer',
    orderIndex: 1,
  ),
  QuizQuestionModel(
    id: 'q2',
    questionText: 'Question two?',
    optionA: 'Alpha two',
    optionB: 'Beta two',
    optionC: 'Gamma two',
    optionD: 'Delta two',
    orderIndex: 2,
  ),
];

Future<void> pumpExamWidget(WidgetTester tester, Widget child) async {
  await tester.binding.setSurfaceSize(const Size(900, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(body: SizedBox(height: 900, width: 900, child: child)),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeExamSoundService sounds;

  setUp(() {
    sounds = FakeExamSoundService();
  });

  testWidgets('onboarding advances step by step then starts exam', (
    tester,
  ) async {
    var started = false;

    await pumpExamWidget(
      tester,
      FinalExamOnboarding(
        steps: const [
          FinalExamOnboardingStep(
            icon: Icons.celebration_rounded,
            titleKey: 'training.final_exam.flow.congrats_title',
            bodyKey: 'training.final_exam.flow.congrats_body',
            accent: AppColors.equality,
          ),
          FinalExamOnboardingStep(
            icon: Icons.rocket_launch_rounded,
            titleKey: 'training.final_exam.flow.ready_title',
            bodyKey: 'training.final_exam.flow.ready_body',
            accent: AppColors.impact,
          ),
        ],
        onStart: () => started = true,
      ),
    );

    expect(find.byIcon(Icons.celebration_rounded), findsOneWidget);
    expect(find.byIcon(Icons.rocket_launch_rounded), findsNothing);

    await tester.tap(find.byType(PrimaryCTABar));
    await tester.pump(FinalExamConstants.pageTransition);
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byIcon(Icons.rocket_launch_rounded), findsOneWidget);

    await tester.tap(find.byType(PrimaryCTABar));
    await tester.pump();

    expect(started, isTrue);
  });

  testWidgets('selecting an option locks choices and reports answer', (
    tester,
  ) async {
    String? answeredQuestionId;
    String? answeredOption;

    await pumpExamWidget(
      tester,
      FinalExamQuestionScreen(
        questions: _sampleQuestions,
        questionIndex: 0,
        answers: const {},
        questionSeconds: 60,
        onAnswer: (questionId, option) {
          answeredQuestionId = questionId;
          answeredOption = option;
        },
        onTimeoutContinue: () {},
        soundPlayer: sounds,
      ),
    );

    expect(find.text('Question one?'), findsOneWidget);

    await tester.tap(find.text('Alpha answer'));
    await tester.pump(FinalExamConstants.answerAdvanceDelay);
    await tester.pump();

    expect(answeredQuestionId, 'q1');
    expect(answeredOption, 'A');
    expect(sounds.played, [ExamSound.answerSelected]);

    final betaOpacity = tester.widget<AnimatedOpacity>(
      find.ancestor(
        of: find.text('Beta answer'),
        matching: find.byType(AnimatedOpacity),
      ),
    );
    expect(betaOpacity.opacity, lessThan(1));
  });

  testWidgets('timer expiry shows message then auto continues', (tester) async {
    var continued = false;

    await pumpExamWidget(
      tester,
      FinalExamQuestionScreen(
        questions: _sampleQuestions,
        questionIndex: 0,
        answers: const {},
        questionSeconds: 2,
        timeoutAdvanceDelay: const Duration(milliseconds: 400),
        onAnswer: (_, _) {},
        onTimeoutContinue: () => continued = true,
        soundPlayer: sounds,
      ),
    );

    await tester.pump(const Duration(seconds: 1));
    expect(continued, isFalse);
    expect(find.byIcon(Icons.timer_off_rounded), findsNothing);
    expect(sounds.played, [ExamSound.timerTick]);

    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    expect(find.byIcon(Icons.timer_off_rounded), findsOneWidget);
    expect(continued, isFalse);
    expect(sounds.played, [ExamSound.timerTick, ExamSound.timeUp]);

    await tester.pump(const Duration(milliseconds: 400));

    expect(continued, isTrue);
  });

  testWidgets('plays timer tick on each countdown second', (tester) async {
    await pumpExamWidget(
      tester,
      FinalExamQuestionScreen(
        questions: _sampleQuestions,
        questionIndex: 0,
        answers: const {},
        questionSeconds: 5,
        onAnswer: (_, _) {},
        onTimeoutContinue: () {},
        soundPlayer: sounds,
      ),
    );

    expect(sounds.played, isEmpty);

    await tester.pump(const Duration(seconds: 1));
    expect(sounds.played, [ExamSound.timerTick]);

    await tester.pump(const Duration(seconds: 1));
    expect(sounds.played, [ExamSound.timerTick, ExamSound.timerTick]);
  });
}
