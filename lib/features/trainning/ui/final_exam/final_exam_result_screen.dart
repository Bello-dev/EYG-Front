import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../model/training_models.dart';
import '../training_tokens.dart';
import 'exam_sound_service.dart';
import 'final_exam_animations.dart';

class FinalExamResultScreen extends StatefulWidget {
  const FinalExamResultScreen({
    super.key,
    required this.attempt,
    required this.minPassScore,
    required this.onRetry,
    required this.soundPlayer,
  });

  final QuizAttemptModel attempt;
  final int minPassScore;
  final VoidCallback onRetry;
  final ExamSoundPlayer soundPlayer;

  @override
  State<FinalExamResultScreen> createState() => _FinalExamResultScreenState();
}

class _FinalExamResultScreenState extends State<FinalExamResultScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.attempt.passed) {
      Future<void>.delayed(const Duration(milliseconds: 400), () {
        if (!mounted) return;
        unawaited(widget.soundPlayer.play(ExamSound.certificateUnlocked));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final passed = widget.attempt.passed;
    final accent = passed ? AppColors.impact : AppColors.equality;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.background,
            if (passed)
              AppColors.impact.withValues(alpha: 0.06)
            else
              AppColors.equality.withValues(alpha: 0.08),
            AppColors.backgroundWarm,
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(maxWidth: 440),
                    padding: const EdgeInsets.fromLTRB(24, 32, 24, 28),
                    decoration: TrainingTokens.editorialCardDecoration(
                      backgroundColor: AppColors.surface,
                      borderColor: accent.withValues(alpha: 0.28),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FinalExamScaleIn(
                          child: Icon(
                            passed
                                ? Icons.workspace_premium_rounded
                                : Icons.auto_awesome_rounded,
                            size: 64,
                            color: accent,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          passed
                              ? tr(
                                  'training.final_exam.flow.result_passed_title',
                                )
                              : tr(
                                  'training.final_exam.flow.result_failed_title',
                                ),
                          textAlign: TextAlign.center,
                          style: AppTextStyles.headlineSmall.copyWith(
                            fontWeight: FontWeight.w900,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          passed
                              ? tr(
                                  'training.final_exam.flow.result_passed_body',
                                  namedArgs: {
                                    'score': '${widget.attempt.scorePercent}',
                                  },
                                )
                              : tr(
                                  'training.final_exam.flow.result_failed_body',
                                  namedArgs: {
                                    'score': '${widget.attempt.scorePercent}',
                                    'min': '${widget.minPassScore}',
                                  },
                                ),
                          textAlign: TextAlign.center,
                          style: AppTextStyles.bodyLarge.copyWith(
                            color: AppColors.textSecondary,
                            height: 1.45,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (!passed) ...[
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: widget.onRetry,
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text(tr('training.final_exam.flow.retry_button')),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      minimumSize: const Size.fromHeight(52),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              if (passed) ...[
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => context.push(RoutePaths.certificates),
                    icon: const Icon(Icons.workspace_premium_rounded),
                    label: Text(tr('training.open_certificate')),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.impact,
                      minimumSize: const Size.fromHeight(52),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => context.pop(),
                  icon: const Icon(Icons.arrow_back_rounded),
                  label: Text(tr('training.final_exam.flow.back_to_course')),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
