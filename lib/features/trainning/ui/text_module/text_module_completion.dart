import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

typedef TextModuleCompletionCallback = void Function({
  required int scrollPercent,
  required int timeSpentSeconds,
});

class TextModuleCompletionLogic {
  const TextModuleCompletionLogic._();

  static bool isShortContent(double maxScrollExtent) => maxScrollExtent <= 0;

  static bool hasReachedBottom({
    required double pixels,
    required double maxScrollExtent,
  }) =>
      maxScrollExtent > 0 && pixels >= maxScrollExtent;

  static int remainingDwellSeconds({
    required int minimumDwellSeconds,
    required int elapsedSeconds,
  }) =>
      (minimumDwellSeconds - elapsedSeconds).clamp(0, minimumDwellSeconds);
}

class TextModuleCompletionTracker {
  TextModuleCompletionTracker({
    required this.scrollController,
    required this.minimumDwellSeconds,
    required this.elapsedSeconds,
    required this.onComplete,
  });

  final ScrollController scrollController;
  final int minimumDwellSeconds;
  final int Function() elapsedSeconds;
  final TextModuleCompletionCallback onComplete;

  Timer? _shortContentTimer;
  bool _shortContentScheduled = false;
  bool _completed = false;

  void attach() {
    scrollController.addListener(_handleScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _scheduleShortContentCompletion());
  }

  void detach() {
    scrollController.removeListener(_handleScroll);
    _shortContentTimer?.cancel();
    _shortContentTimer = null;
  }

  void reset() {
    _completed = false;
    _shortContentScheduled = false;
    _shortContentTimer?.cancel();
    _shortContentTimer = null;
    WidgetsBinding.instance.addPostFrameCallback((_) => _scheduleShortContentCompletion());
  }

  double readingProgress() {
    if (!scrollController.hasClients) {
      return 0;
    }
    final position = scrollController.position;
    if (position.maxScrollExtent <= 0) {
      return 1;
    }
    return (position.pixels / position.maxScrollExtent).clamp(0.0, 1.0);
  }

  void _handleScroll() {
    if (_completed || !scrollController.hasClients) {
      return;
    }
    final position = scrollController.position;
    if (TextModuleCompletionLogic.hasReachedBottom(
      pixels: position.pixels,
      maxScrollExtent: position.maxScrollExtent,
    )) {
      _markCompleted(scrollPercent: 100);
    }
  }

  void _scheduleShortContentCompletion() {
    if (_completed || _shortContentScheduled || !scrollController.hasClients) {
      return;
    }
    final position = scrollController.position;
    if (!TextModuleCompletionLogic.isShortContent(position.maxScrollExtent)) {
      return;
    }

    _shortContentScheduled = true;
    final remainingSeconds = TextModuleCompletionLogic.remainingDwellSeconds(
      minimumDwellSeconds: minimumDwellSeconds,
      elapsedSeconds: elapsedSeconds(),
    );
    if (remainingSeconds <= 0) {
      _markCompleted(scrollPercent: 100);
      return;
    }

    _shortContentTimer?.cancel();
    _shortContentTimer = Timer(Duration(seconds: remainingSeconds), () {
      if (_completed) {
        return;
      }
      _markCompleted(scrollPercent: 100);
    });
  }

  void _markCompleted({required int scrollPercent}) {
    if (_completed) {
      return;
    }
    _completed = true;
    _shortContentTimer?.cancel();
    onComplete(
      scrollPercent: scrollPercent,
      timeSpentSeconds: elapsedSeconds().clamp(minimumDwellSeconds, 1 << 30),
    );
  }
}

class TextReadingProgressBar extends StatelessWidget {
  const TextReadingProgressBar({
    required this.progress,
    super.key,
  });

  final double progress;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 2,
      child: LinearProgressIndicator(
        value: progress.clamp(0, 1),
        backgroundColor: AppColors.primary.withValues(alpha: 0.08),
        valueColor: const AlwaysStoppedAnimation<Color>(AppColors.integrity),
        minHeight: 2,
      ),
    );
  }
}
