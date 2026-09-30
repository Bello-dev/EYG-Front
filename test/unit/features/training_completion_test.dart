import 'package:flutter_test/flutter_test.dart';
import 'package:omundu/features/trainning/training_completion.dart';

void main() {
  group('web video progression bypass', () {
    test('allows a video to continue on web', () {
      expect(
        TrainingCompletion.bypassesVideoProgressOnWeb(
          isWeb: true,
          contentType: 'VIDEO_MP4',
        ),
        isTrue,
      );
    });

    test('keeps strict progress for native video and non-video modules', () {
      expect(
        TrainingCompletion.bypassesVideoProgressOnWeb(
          isWeb: false,
          contentType: 'VIDEO_MP4',
        ),
        isFalse,
      );
      expect(
        TrainingCompletion.bypassesVideoProgressOnWeb(
          isWeb: true,
          contentType: 'AUDIO_MP3',
        ),
        isFalse,
      );
    });
  });

  group('TrainingCompletion', () {
    test('requires 98% of duration for video completion', () {
      expect(TrainingCompletion.hasReachedVideoThreshold(97, 100), isFalse);
      expect(TrainingCompletion.hasReachedVideoThreshold(98, 100), isTrue);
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

    test(
      'resolveMediaDurationSeconds prefers player duration then position',
      () {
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
        expect(TrainingCompletion.resolveMediaDurationSeconds(), isNull);
      },
    );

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
