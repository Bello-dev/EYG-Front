import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../core/layout/responsive.dart';
import '../../../../core/theme/app_colors.dart';
import '../../model/admin_models.dart';

class AdminQuizPreviewBody extends StatelessWidget {
  const AdminQuizPreviewBody({
    super.key,
    required this.quiz,
    this.title,
    this.showQuestionDuration = false,
  });

  final AdminQuizModel quiz;
  final String? title;
  final bool showQuestionDuration;

  @override
  Widget build(BuildContext context) {
    if (!quiz.exists || quiz.questions.isEmpty) {
      return Padding(
        padding: EdgeInsets.all(context.pageHorizontalPadding),
        child: Text(
          tr('admin.courses_quiz_empty'),
          style: const TextStyle(color: AppColors.textSecondary),
        ),
      );
    }

    return ListView(
      padding: EdgeInsets.fromLTRB(
        context.pageHorizontalPadding,
        16,
        context.pageHorizontalPadding,
        24,
      ),
      children: [
        if (title != null) ...[
          Text(
            title!,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
        ],
        Text(
          tr(
            'admin.courses_quiz_min_score',
            namedArgs: {'score': '${quiz.minPassScore == 0 ? 80 : quiz.minPassScore}'},
          ),
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 20),
        for (var i = 0; i < quiz.questions.length; i++) ...[
          _QuestionPreviewCard(
            question: quiz.questions[i],
            index: i,
            showDuration: showQuestionDuration,
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _QuestionPreviewCard extends StatelessWidget {
  const _QuestionPreviewCard({
    required this.question,
    required this.index,
    this.showDuration = false,
  });

  final AdminQuizQuestionModel question;
  final int index;
  final bool showDuration;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.primary.withValues(alpha: 0.1)),
    ),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr(
              'admin.courses_question_number',
              namedArgs: {'number': '${index + 1}'},
            ),
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              color: AppColors.primaryDark,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            question.questionText,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
          if (showDuration) ...[
            const SizedBox(height: 8),
            Text(
              tr(
                'admin.courses_question_duration_value',
                namedArgs: {'seconds': '${question.durationSeconds}'},
              ),
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ],
          const SizedBox(height: 12),
          for (final entry in [
            ('A', question.optionA),
            ('B', question.optionB),
            ('C', question.optionC),
            ('D', question.optionD),
          ])
            _OptionRow(
              label: entry.$1,
              text: entry.$2,
              isCorrect: question.correctOption == entry.$1,
            ),
        ],
      ),
    ),
  );
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.label,
    required this.text,
    required this.isCorrect,
  });

  final String label;
  final String text;
  final bool isCorrect;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isCorrect
                ? AppColors.success.withValues(alpha: 0.15)
                : AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isCorrect ? AppColors.success : AppColors.divider,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w900,
              color: isCorrect ? AppColors.success : AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(text)),
        if (isCorrect)
          const Icon(Icons.check_circle, color: AppColors.success, size: 18),
      ],
    ),
  );
}
