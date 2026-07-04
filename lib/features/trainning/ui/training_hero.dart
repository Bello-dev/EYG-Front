import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../model/training_models.dart';
import 'progress_pill.dart';
import 'training_tokens.dart';

class TrainingHero extends StatelessWidget {
  const TrainingHero({
    super.key,
    required this.course,
    required this.globalProgressPercent,
    required this.sectionQuizzesPassedCount,
    required this.sectionQuizzesTotal,
    required this.finalUnlocked,
    this.adminMode = false,
    this.trailing,
  });

  final CourseModel course;
  final double globalProgressPercent;
  final int sectionQuizzesPassedCount;
  final int sectionQuizzesTotal;
  final bool finalUnlocked;
  final bool adminMode;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final progress = TrainingTokens.clamp01(globalProgressPercent / 100);
    final courseType = course.isCertificationCourse
        ? tr('training.course_type_certification')
        : tr('training.course_type_course');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 18),
      decoration: BoxDecoration(gradient: TrainingTokens.inkGradient()),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ProgressPill(
                label: courseType,
                icon: course.isCertificationCourse
                    ? Icons.workspace_premium_rounded
                    : Icons.school_rounded,
              ),
              if (!adminMode) ...[
                ProgressPill(
                  label: tr(
                    'training.course_complete_percent',
                    namedArgs: {
                      'percent': globalProgressPercent.toStringAsFixed(0),
                    },
                  ),
                  icon: Icons.bolt_rounded,
                  tone: progress >= 1
                      ? ProgressPillTone.success
                      : ProgressPillTone.neutral,
                ),
                ProgressPill(
                  label: tr(
                    'training.quizzes_progress',
                    namedArgs: {
                      'passed': '$sectionQuizzesPassedCount',
                      'total': '$sectionQuizzesTotal',
                    },
                  ),
                  icon: Icons.quiz_rounded,
                  tone: sectionQuizzesTotal > 0 &&
                          sectionQuizzesPassedCount == sectionQuizzesTotal
                      ? ProgressPillTone.success
                      : ProgressPillTone.neutral,
                ),
                ProgressPill(
                  label: context.tr('training.final_exam.pill_label'),
                  icon: finalUnlocked
                      ? Icons.lock_open_rounded
                      : Icons.lock_rounded,
                  tone: finalUnlocked
                      ? ProgressPillTone.success
                      : ProgressPillTone.warning,
                ),
              ],
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 16),
          Text(
            course.title,
            style: AppTextStyles.headlineLarge.copyWith(
              color: AppColors.white,
              height: 1.06,
              fontWeight: FontWeight.w800,
            ),
          ),
          if ((course.description ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              course.description!,
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.white.withValues(alpha: 0.82),
                height: 1.35,
              ),
            ),
          ],
          if (!adminMode) ...[
            const SizedBox(height: 16),
            _ProgressMeter(progress: progress),
          ],
        ],
      ),
    );
  }
}

class _ProgressMeter extends StatelessWidget {
  const _ProgressMeter({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) => Container(
        height: 14,
        decoration: BoxDecoration(
          color: AppColors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppColors.white.withValues(alpha: 0.14)),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) => Align(
            alignment: Alignment.centerLeft,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 450),
              curve: Curves.easeOutCubic,
              width: constraints.maxWidth * progress,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: LinearGradient(
                  colors: [
                    AppColors.equality.withValues(alpha: 0.95),
                    AppColors.integrity.withValues(alpha: 0.95),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

