import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/features/trainning/model/training_models.dart';
import 'package:mentor_her/features/trainning/ui/final_exam/final_exam_logic.dart';

void main() {
  group('nextQuestionIndex', () {
    test('returns next index while questions remain', () {
      expect(nextQuestionIndex(0, 3), 1);
      expect(nextQuestionIndex(1, 3), 2);
    });

    test('returns null after the last question', () {
      expect(nextQuestionIndex(2, 3), isNull);
      expect(nextQuestionIndex(0, 0), isNull);
    });
  });

  group('examProgressRatio', () {
    test('computes ratio from current position', () {
      expect(examProgressRatio(1, 4), 0.25);
      expect(examProgressRatio(4, 4), 1);
      expect(examProgressRatio(0, 0), 0);
    });
  });

  group('shuffledExamQuestions', () {
    test('keeps all questions and can change order', () {
      const questions = [
        QuizQuestionModel(
          id: 'q1',
          questionText: 'First',
          optionA: 'a',
          optionB: 'b',
          optionC: 'c',
          optionD: 'd',
          orderIndex: 1,
        ),
        QuizQuestionModel(
          id: 'q2',
          questionText: 'Second',
          optionA: 'a',
          optionB: 'b',
          optionC: 'c',
          optionD: 'd',
          orderIndex: 2,
        ),
        QuizQuestionModel(
          id: 'q3',
          questionText: 'Third',
          optionA: 'a',
          optionB: 'b',
          optionC: 'c',
          optionD: 'd',
          orderIndex: 3,
        ),
      ];

      final shuffled = shuffledExamQuestions(questions, random: Random(1));
      expect(shuffled.map((q) => q.id).toSet(), {'q1', 'q2', 'q3'});
      expect(shuffled.first.id, isNot('q1'));
    });
  });

  group('clampQuestionSeconds', () {
    test('clamps to 10-180 seconds', () {
      expect(clampQuestionSeconds(300), 180);
      expect(clampQuestionSeconds(5), 10);
      expect(clampQuestionSeconds(40), 40);
    });
  });

  group('questionDurationSeconds', () {
    test('uses configured duration when present', () {
      const question = QuizQuestionModel(
        id: 'q1',
        questionText: 'Q',
        optionA: 'a',
        optionB: 'b',
        optionC: 'c',
        optionD: 'd',
        durationSeconds: 90,
      );
      expect(questionDurationSeconds(question), 90);
    });
  });

  group('sortedExamQuestions', () {
    test('sorts by orderIndex', () {
      const questions = [
        QuizQuestionModel(
          id: 'q2',
          questionText: 'Second',
          optionA: 'a',
          optionB: 'b',
          optionC: 'c',
          optionD: 'd',
          orderIndex: 2,
        ),
        QuizQuestionModel(
          id: 'q1',
          questionText: 'First',
          optionA: 'a',
          optionB: 'b',
          optionC: 'c',
          optionD: 'd',
          orderIndex: 1,
        ),
      ];

      final sorted = sortedExamQuestions(questions);
      expect(sorted.map((q) => q.id).toList(), ['q1', 'q2']);
    });
  });
}
