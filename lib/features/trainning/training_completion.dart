/// Shared completion thresholds aligned with backend LMS rules.
abstract class TrainingCompletion {
  static const double videoThresholdRatio = 0.98;
  static const double minActiveTimeRatio = 0.7;

  /// Browser media events are not reliable on every mobile browser. Videos
  /// remain freely navigable on web; native applications keep strict tracking.
  static bool bypassesVideoProgressOnWeb({
    required bool isWeb,
    required String contentType,
  }) => isWeb && contentType == 'VIDEO_MP4';

  static bool hasReachedVideoThreshold(
    int positionSeconds,
    int durationSeconds,
  ) {
    if (durationSeconds <= 0) return false;
    return positionSeconds >= (durationSeconds * videoThresholdRatio).ceil();
  }

  static bool hasReachedVideoThresholdDuration(
    Duration position,
    Duration duration,
  ) {
    if (duration.inMilliseconds <= 0) return false;
    return position.inMilliseconds >=
        (duration.inMilliseconds * videoThresholdRatio).round();
  }

  static int minActiveTimeSeconds(int durationSeconds) {
    if (durationSeconds <= 0) return 1;
    return (durationSeconds * minActiveTimeRatio).ceil();
  }

  static int effectiveTimeSpentSeconds({
    required int durationSeconds,
    required int elapsedSeconds,
    int minimum = 1,
  }) {
    final elapsed = elapsedSeconds < minimum ? minimum : elapsedSeconds;
    final minActive = minActiveTimeSeconds(durationSeconds);
    return elapsed < minActive ? minActive : elapsed;
  }

  /// Prefer player-reported duration; fall back to playhead at end of stream.
  static int? resolveMediaDurationSeconds({
    int? durationSeconds,
    int? positionSeconds,
  }) {
    if (durationSeconds != null && durationSeconds > 0) {
      return durationSeconds;
    }
    if (positionSeconds != null && positionSeconds > 0) {
      return positionSeconds;
    }
    return null;
  }
}
