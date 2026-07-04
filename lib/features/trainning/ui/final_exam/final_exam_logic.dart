import 'dart:math';

import '../../model/training_models.dart';
import 'final_exam_constants.dart';

enum FinalExamPhase { onboarding, questions, submitting, result }

/// Returns the next question index, or null when the exam is finished.
int? nextQuestionIndex(int currentIndex, int totalQuestions) {
  if (totalQuestions <= 0) return null;
  final next = currentIndex + 1;
  return next < totalQuestions ? next : null;
}

/// Progress ratio for the exam bar (0..1).
double examProgressRatio(int answeredCount, int totalQuestions) {
  if (totalQuestions <= 0) return 0;
  return (answeredCount / totalQuestions).clamp(0, 1);
}

/// Clamp per-question timer to the exam anti-cheat window.
int clampQuestionSeconds(int seconds) {
  return seconds.clamp(
    FinalExamConstants.questionSecondsMin,
    FinalExamConstants.questionSecondsMax,
  );
}

/// Randomize question order for each exam attempt.
List<QuizQuestionModel> shuffledExamQuestions(
  List<QuizQuestionModel> questions, {
  Random? random,
}) {
  final copy = [...questions];
  copy.shuffle(random ?? Random());
  return copy;
}

int questionDurationSeconds(QuizQuestionModel question) {
  final configured = question.durationSeconds;
  if (configured > 0) {
    return clampQuestionSeconds(configured);
  }
  return clampQuestionSeconds(FinalExamConstants.questionSeconds);
}

/// Sort questions by order index (used outside the live exam flow).
List<QuizQuestionModel> sortedExamQuestions(List<QuizQuestionModel> questions) {
  final copy = [...questions];
  copy.sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
  return copy;
}
