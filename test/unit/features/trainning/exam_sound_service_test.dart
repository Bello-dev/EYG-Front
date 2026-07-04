import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/features/trainning/ui/final_exam/exam_sound_service.dart';

void main() {
  group('FakeExamSoundService', () {
    test('records played sounds in order', () async {
      final sounds = FakeExamSoundService();

      await sounds.play(ExamSound.answerSelected);
      await sounds.play(ExamSound.timeUp);
      await sounds.play(ExamSound.examComplete);

      expect(
        sounds.played,
        [
          ExamSound.answerSelected,
          ExamSound.timeUp,
          ExamSound.examComplete,
        ],
      );
    });

    test('prepare is a no-op', () async {
      final sounds = FakeExamSoundService();
      await sounds.prepare();
      expect(sounds.played, isEmpty);
    });
  });

  group('ExamSoundService asset paths', () {
    test('declares all five final exam sounds', () {
      expect(ExamSound.values, hasLength(5));
      expect(ExamSound.values, contains(ExamSound.answerSelected));
      expect(ExamSound.values, contains(ExamSound.timerTick));
      expect(ExamSound.values, contains(ExamSound.timeUp));
      expect(ExamSound.values, contains(ExamSound.examComplete));
      expect(ExamSound.values, contains(ExamSound.certificateUnlocked));
    });
  });
}
