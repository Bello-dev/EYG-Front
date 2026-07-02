import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/features/trainning/training_completion.dart';

void main() {
  group('TrainingCompletion', () {
    test('requires 98% of duration for video completion', () {
      expect(
        TrainingCompletion.hasReachedVideoThreshold(97, 100),
        isFalse,
      );
      expect(
        TrainingCompletion.hasReachedVideoThreshold(98, 100),
        isTrue,
      );
    });

    test('effectiveTimeSpentSeconds enforces 70% minimum active time', () {
      expect(
        TrainingCompletion.effectiveTimeSpentSeconds(
          durationSeconds: 600,
          elapsedSeconds: 30,
        ),
        420,
      );
    });

    test('resolveMediaDurationSeconds prefers player duration then position', () {
      expect(
        TrainingCompletion.resolveMediaDurationSeconds(
          durationSeconds: 480,
          positionSeconds: 472,
        ),
        480,
      );
      expect(
        TrainingCompletion.resolveMediaDurationSeconds(
          durationSeconds: 0,
          positionSeconds: 472,
        ),
        472,
      );
      expect(
        TrainingCompletion.resolveMediaDurationSeconds(
          durationSeconds: null,
          positionSeconds: null,
        ),
        isNull,
      );
    });

    test('hasReachedVideoThreshold works with estimated duration fallback', () {
      const estimatedDuration = 180;
      const watchedSeconds = 177;
      expect(
        TrainingCompletion.hasReachedVideoThreshold(
          watchedSeconds,
          estimatedDuration,
        ),
        isTrue,
      );
    });
  });
}
