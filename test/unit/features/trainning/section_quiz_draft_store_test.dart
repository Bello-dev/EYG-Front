import 'package:flutter_test/flutter_test.dart';
import 'package:omundu/features/trainning/services/section_quiz_draft_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const store = SectionQuizDraftStore();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('restores a draft only for the same learner and question set', () async {
    await store.write(
      userId: 'learner-a',
      courseId: 'course-a',
      sectionId: 'section-a',
      quizId: 'quiz-a',
      draft: const SectionQuizDraft(
        questionFingerprint: 'question-set-v1',
        answers: {'question-1': 'B'},
        questionIndex: 1,
      ),
    );

    final restored = await store.read(
      userId: 'learner-a',
      courseId: 'course-a',
      sectionId: 'section-a',
      quizId: 'quiz-a',
      questionFingerprint: 'question-set-v1',
    );
    final otherLearner = await store.read(
      userId: 'learner-b',
      courseId: 'course-a',
      sectionId: 'section-a',
      quizId: 'quiz-a',
      questionFingerprint: 'question-set-v1',
    );

    expect(restored?.answers, {'question-1': 'B'});
    expect(restored?.questionIndex, 1);
    expect(otherLearner, isNull);
  });

  test('invalidates a draft when its quiz questions change', () async {
    await store.write(
      userId: 'learner-a',
      courseId: 'course-a',
      sectionId: 'section-a',
      quizId: 'quiz-a',
      draft: const SectionQuizDraft(
        questionFingerprint: 'question-set-v1',
        answers: {'question-1': 'C'},
        questionIndex: 1,
      ),
    );

    final restored = await store.read(
      userId: 'learner-a',
      courseId: 'course-a',
      sectionId: 'section-a',
      quizId: 'quiz-a',
      questionFingerprint: 'question-set-v2',
    );

    expect(restored, isNull);
  });
}
