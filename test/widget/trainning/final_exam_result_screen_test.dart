import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/features/trainning/model/training_models.dart';
import 'package:mentor_her/features/trainning/ui/final_exam/exam_sound_service.dart';
import 'package:mentor_her/features/trainning/ui/final_exam/final_exam_result_screen.dart';

void main() {
  testWidgets('plays certificate sound when exam is passed', (tester) async {
    final sounds = FakeExamSoundService();
    final attempt = QuizAttemptModel(
      id: 'a1',
      quizId: 'q1',
      sectionId: null,
      courseId: 'c1',
      scorePercent: 85,
      passed: true,
      answers: const {},
      createdAt: DateTime(2026, 1),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: FinalExamResultScreen(
          attempt: attempt,
          minPassScore: 70,
          onRetry: () {},
          soundPlayer: sounds,
        ),
      ),
    );
    await tester.pump();
    expect(sounds.played, isEmpty);

    await tester.pump(const Duration(milliseconds: 400));
    expect(sounds.played, [ExamSound.certificateUnlocked]);
  });

  testWidgets('does not play certificate sound when exam is failed', (
    tester,
  ) async {
    final sounds = FakeExamSoundService();
    final attempt = QuizAttemptModel(
      id: 'a2',
      quizId: 'q1',
      sectionId: null,
      courseId: 'c1',
      scorePercent: 40,
      passed: false,
      answers: const {},
      createdAt: DateTime(2026, 1),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: FinalExamResultScreen(
          attempt: attempt,
          minPassScore: 70,
          onRetry: () {},
          soundPlayer: sounds,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(sounds.played, isEmpty);
  });
}
