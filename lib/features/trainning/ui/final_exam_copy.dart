import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';

import '../../../repositories/training_repository.dart';

String finalExamBadgeLabel(
  BuildContext context, {
  required bool courseCompleted,
  required bool canUnlock,
}) {
  if (courseCompleted) {
    return context.tr('training.final_exam.badge_certified');
  }
  if (canUnlock) return context.tr('training.final_exam.badge_ready');
  return context.tr('training.final_exam.badge_locked');
}

String finalExamUnlockHint(
  BuildContext context, {
  required FinalQuizUnlockResult? unlock,
  required bool courseCompleted,
}) {
  if (courseCompleted) return context.tr('training.certificate_available');

  final result = unlock;
  if (result == null) {
    return context.tr('training.final_exam.unlock_default');
  }
  if (result.canUnlock) return context.tr('training.final_exam.unlock_ready');

  if (!result.allSectionQuizzesPassed) {
    return context.tr('training.final_exam.unlock_sections_hint');
  }

  if (result.globalProgressPercent < result.minRequired) {
    return context.tr(
      'training.final_exam.unlock_progress_hint',
      namedArgs: {
        'current': result.globalProgressPercent.toStringAsFixed(0),
        'min': result.minRequired.toStringAsFixed(0),
      },
    );
  }

  return context.tr('training.final_exam.unlock_default');
}
