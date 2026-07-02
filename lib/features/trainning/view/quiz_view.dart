import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/layout/responsive.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/shimmer/shimmer_skeletons.dart';
import '../model/training_models.dart';
import '../providers/training_provider.dart';
import '../ui/final_exam_copy.dart';
import '../ui/primary_cta_bar.dart';

/// Quiz View — section quiz submission and final quiz status.
class QuizView extends ConsumerStatefulWidget {
  const QuizView({
    super.key,
    required this.courseId,
    this.sectionId,
    this.isFinalQuiz = false,
  });
  final String courseId;
  final String? sectionId;
  final bool isFinalQuiz;

  @override
  ConsumerState<QuizView> createState() => _QuizViewState();
}

class _QuizViewState extends ConsumerState<QuizView> {
  final Map<String, String> _answers = {};
  QuizModel? _finalQuiz;
  bool _finalQuizLoading = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      final notifier = ref.read(trainingProvider.notifier);
      final state = ref.read(trainingProvider);
      if (state.selectedCourse?.id != widget.courseId) {
        await notifier.loadCourseDetail(widget.courseId);
      }

      // If this is the final quiz, load the questions
      if (widget.isFinalQuiz) {
        setState(() {
          _finalQuizLoading = true;
        });
        final quiz = await notifier.loadFinalQuiz(widget.courseId);
        if (mounted) {
          setState(() {
            _finalQuiz = quiz;
            _finalQuizLoading = false;
          });
        }
        return;
      }

      final updated = ref.read(trainingProvider);
      if (widget.isFinalQuiz) {
        return;
      }

      final courseSections =
          updated.selectedCourse?.sections ?? const <SectionModel>[];
      var resolvedSectionId = widget.sectionId;
      if (resolvedSectionId == null ||
          !courseSections.any((section) => section.id == resolvedSectionId)) {
        for (final section in courseSections) {
          if (!notifier.sectionModulesComplete(section)) {
            resolvedSectionId = section.id;
            break;
          }
        }

        resolvedSectionId ??= courseSections.isNotEmpty
            ? courseSections.first.id
            : null;
      }

      if (resolvedSectionId != null) {
        notifier.setActiveSection(resolvedSectionId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(trainingProvider);
    final course = state.selectedCourse;

    if (widget.isFinalQuiz) {
      return _buildFinalQuizState(context, state, course);
    }

    final section = _findSection(
      course,
      state.activeSectionId ?? widget.sectionId,
    );
    final questions = section?.quiz?.questions ?? <QuizQuestionModel>[];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(section?.title ?? tr('training.quiz_section_fallback')),
        backgroundColor: AppColors.background,
      ),
      body: _buildSectionQuizBody(state, course, section, questions),
    );
  }

  SectionModel? _findSection(CourseModel? course, String? sectionId) {
    if (course == null || sectionId == null) {
      return null;
    }
    for (final section in course.sections) {
      if (section.id == sectionId) {
        return section;
      }
    }
    return null;
  }

  Widget _buildFinalQuizState(
    BuildContext context,
    TrainingState state,
    CourseModel? course,
  ) {
    final unlock = state.finalUnlockResult;
    final quiz = _finalQuiz;
    final questions = quiz?.questions ?? const <QuizQuestionModel>[];

    if (state.isLoading && course == null) {
      return const CourseDetailSkeleton();
    }

    if (state.errorMessage != null && course == null) {
      return ErrorStateWidget(
        message: state.errorMessage!,
        onRetry: () => ref
            .read(trainingProvider.notifier)
            .loadCourseDetail(widget.courseId),
      );
    }

    if (course == null || unlock == null) {
      return EmptyStateWidget(
        title: tr('training.quiz_final_title'),
        subtitle: tr('training.quiz_final_empty_subtitle'),
        icon: Icons.workspace_premium_outlined,
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(tr('training.quiz_final_title')),
        backgroundColor: AppColors.background,
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.zero,
              child: ResponsiveWidthLimiter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SummaryCard(
                      title: tr('training.quiz_final_status'),
                      icon: Icons.workspace_premium_rounded,
                      color: unlock.canUnlock
                          ? AppColors.success
                          : AppColors.warning,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            unlock.canUnlock
                                ? tr('training.quiz_unlocked_ready')
                                : tr('training.quiz_still_locked'),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            finalExamUnlockHint(
                              context,
                              unlock: unlock,
                              courseCompleted: false,
                            ),
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            tr(
                              'training.quiz_global_progress',
                              namedArgs: {
                                'percent': unlock.globalProgressPercent
                                    .toStringAsFixed(0),
                              },
                            ),
                          ),
                          Text(
                            tr(
                              'training.quiz_minimum_required',
                              namedArgs: {
                                'percent': unlock.minRequired.toStringAsFixed(
                                  0,
                                ),
                              },
                            ),
                          ),
                          Text(
                            unlock.allSectionQuizzesPassed
                                ? tr('training.quiz_all_sections_passed')
                                : tr('training.quiz_sections_pending'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (state.lastQuizWasFinal &&
                        state.lastQuizAttempt?.pendingSync == true) ...[
                      _SummaryCard(
                        title: tr('training.quiz_pending_validation_title'),
                        icon: Icons.schedule_send_rounded,
                        color: AppColors.primary,
                        child: Text(
                          tr('training.quiz_pending_validation_message'),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (state.courseCompleted) ...[
                      _SummaryCard(
                        title: tr('training.quiz_course_completed'),
                        icon: Icons.verified_rounded,
                        color: AppColors.success,
                        child: Text(
                          tr(
                            'training.quiz_final_score',
                            namedArgs: {
                              'score':
                                  '${state.finalCourseScore ?? state.lastQuizAttempt?.scorePercent ?? 0}',
                            },
                          ),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () => context.push(RoutePaths.certificates),
                        icon: const Icon(Icons.download_rounded),
                        label: Text(tr('training.open_certificate')),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.success,
                          minimumSize: const Size.fromHeight(52),
                        ),
                      ),
                    ] else ...[
                      if (_finalQuizLoading)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (questions.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.08),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tr('training.quiz_questions_unavailable'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                tr('training.quiz_refresh_hint'),
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        )
                      else ...[
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.quiz_rounded,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      tr('training.quiz_final_title'),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 16,
                                      ),
                                    ),
                                    Text(
                                      tr(
                                        'training.quiz_answer_all',
                                        namedArgs: {
                                          'count': '${questions.length}',
                                        },
                                      ),
                                      style: TextStyle(
                                        color: Colors.grey.shade700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        ...questions.asMap().entries.map(
                          (entry) => _QuestionCard(
                            index: entry.key + 1,
                            question: entry.value,
                            selectedAnswer: _answers[entry.value.id],
                            onSelected: (answer) {
                              setState(() {
                                _answers[entry.value.id] = answer;
                              });
                            },
                          ),
                        ),
                      ],
                    ],
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () => context.pop(),
                      icon: const Icon(Icons.arrow_back_rounded),
                      label: Text(tr('training.quiz_back_to_course')),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        minimumSize: const Size.fromHeight(52),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (!state.courseCompleted && questions.isNotEmpty)
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton.icon(
                  onPressed:
                      _answers.length == questions.length && !state.isLoading
                      ? _submitFinalQuiz
                      : null,
                  icon: state.isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send_rounded),
                  label: Text(
                    state.isLoading
                        ? tr('training.quiz_submitting')
                        : tr('training.quiz_submit_final'),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    disabledBackgroundColor: Colors.grey.shade300,
                    minimumSize: const Size.fromHeight(52),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSectionQuizBody(
    TrainingState state,
    CourseModel? course,
    SectionModel? section,
    List<QuizQuestionModel> questions,
  ) {
    if (state.isLoading && section == null) {
      return const CourseDetailSkeleton();
    }

    if (state.errorMessage != null && section == null) {
      return ErrorStateWidget(
        message: state.errorMessage!,
        onRetry: () => ref
            .read(trainingProvider.notifier)
            .loadCourseDetail(widget.courseId),
      );
    }

    if (course == null || section == null) {
      return EmptyStateWidget(
        title: tr('training.quiz_section_fallback'),
        subtitle: tr('training.quiz_section_empty_subtitle'),
        icon: Icons.quiz_outlined,
      );
    }

    if (state.isLoading && questions.isEmpty) {
      return const CourseDetailSkeleton();
    }

    if (state.errorMessage != null && questions.isEmpty) {
      return ErrorStateWidget(
        message: state.errorMessage!,
        onRetry: () => ref
            .read(trainingProvider.notifier)
            .loadCourseDetail(widget.courseId),
      );
    }

    if (questions.isEmpty) {
      return EmptyStateWidget(
        title: tr('training.quiz_no_quiz_title'),
        subtitle: tr('training.quiz_no_quiz_subtitle'),
        icon: Icons.quiz_outlined,
      );
    }

    if (state.lastQuizAttempt != null &&
        !state.lastQuizWasFinal &&
        state.lastQuizAttempt!.sectionId == section.id) {
      return _buildSectionResult(state, course, section, questions);
    }

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.primaryDeep, AppColors.primaryDark],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.quiz_rounded, color: AppColors.white),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      tr(
                        'training.quiz_answered_progress',
                        namedArgs: {
                          'answered': '${_answers.length}',
                          'total': '${questions.length}',
                        },
                      ),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: AppColors.white,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '${((_answers.length / questions.length) * 100).toStringAsFixed(0)}%',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: AppColors.white.withValues(alpha: 0.9),
                          fontWeight: FontWeight.w900,
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: questions.isEmpty ? 0 : _answers.length / questions.length,
                  minHeight: 10,
                  backgroundColor: AppColors.white.withValues(alpha: 0.12),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    AppColors.equality.withValues(alpha: 0.95),
                  ),
                ),
              ),
            ],
          ),
        ),

        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
            itemCount: questions.length,
            itemBuilder: (context, index) => _QuestionCard(
              index: index + 1,
              question: questions[index],
              selectedAnswer: _answers[questions[index].id],
              onSelected: (answer) {
                setState(() {
                  _answers[questions[index].id] = answer;
                });
              },
            ),
          ),
        ),

        PrimaryCTABar(
          label: state.isLoading
              ? tr('training.quiz_submitting_ellipsis')
              : tr(
                  'training.quiz_submit_section',
                  namedArgs: {
                    'answered': '${_answers.length}',
                    'total': '${questions.length}',
                  },
                ),
          enabled: _answers.length == questions.length && !state.isLoading,
          onPressed: _answers.length == questions.length && !state.isLoading
              ? () => _submitSectionQuiz(section)
              : null,
        ),
      ],
    );
  }

  Widget _buildSectionResult(
    TrainingState state,
    CourseModel course,
    SectionModel section,
    List<QuizQuestionModel> questions,
  ) {
    final attempt = state.lastQuizAttempt!;
    final isPending = attempt.pendingSync;

    return SingleChildScrollView(
      padding: EdgeInsets.zero,
      child: ResponsiveWidthLimiter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SummaryCard(
              title: isPending
                  ? tr('training.quiz_pending_validation_title')
                  : attempt.passed
                  ? tr('training.quiz_section_passed')
                  : tr('training.quiz_section_failed'),
              icon: isPending
                  ? Icons.schedule_send_rounded
                  : attempt.passed
                  ? Icons.celebration_rounded
                  : Icons.replay_rounded,
              color: isPending
                  ? AppColors.primary
                  : attempt.passed
                  ? AppColors.success
                  : AppColors.warning,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isPending)
                    Text(
                      tr('training.quiz_pending_validation_message'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    )
                  else
                    Text(
                      tr(
                        'training.quiz_score',
                        namedArgs: {'percent': '${attempt.scorePercent}'},
                      ),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  const SizedBox(height: 6),
                  if (!isPending)
                    Text(
                      attempt.passed
                          ? tr('training.quiz_passed_message')
                          : tr(
                              'training.quiz_failed_message',
                              namedArgs: {
                                'min':
                                    '${section.quiz?.minPassScore ?? course.minPassScore}',
                              },
                            ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              tr('training.quiz_your_answers'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            ...questions.map((question) {
              final selectedAnswer =
                  attempt.answers[question.id] ?? tr('training.quiz_no_answer');
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: Colors.grey.shade200),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        question.question,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        tr(
                          'training.quiz_your_response',
                          namedArgs: {'answer': selectedAnswer},
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
            if (!isPending && !attempt.passed)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 4, bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.warning.withValues(alpha: 0.18),
                  ),
                ),
                child: Text(
                  tr('training.quiz_retry_hint'),
                  style: const TextStyle(
                    color: AppColors.warning,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            const SizedBox(height: 12),
            if (!isPending && !attempt.passed)
              OutlinedButton.icon(
                onPressed: () {
                  setState(_answers.clear);
                  ref.read(trainingProvider.notifier).clearQuizResult();
                },
                icon: const Icon(Icons.refresh_rounded),
                label: Text(tr('training.quiz_retry_button')),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: () => context.pop(),
              icon: const Icon(Icons.arrow_back_rounded),
              label: Text(tr('training.quiz_back_to_course')),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                minimumSize: const Size.fromHeight(48),
              ),
            ),
            if (state.courseCompleted) ...[
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: () => context.push(RoutePaths.certificates),
                icon: const Icon(Icons.workspace_premium_rounded),
                label: Text(tr('training.open_certificate')),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.success,
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _submitSectionQuiz(SectionModel section) async {
    final quiz = section.quiz;
    if (quiz == null) {
      return;
    }

    await ref
        .read(trainingProvider.notifier)
        .submitSectionQuiz(
          courseId: widget.courseId,
          sectionId: section.id,
          quizId: quiz.id,
          answers: _answers,
        );
  }

  Future<void> _submitFinalQuiz() async {
    final quiz = _finalQuiz;
    if (quiz == null) {
      return;
    }

    final result = await ref
        .read(trainingProvider.notifier)
        .submitFinalQuiz(courseId: widget.courseId, answers: _answers);

    if (!mounted || result == null) {
      return;
    }

    setState(_answers.clear);
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.child,
  });
  final String title;
  final IconData icon;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: EdgeInsets.symmetric(
      horizontal: context.pageHorizontalPadding,
      vertical: 20,
    ),
    decoration: BoxDecoration(
      color: AppColors.surface,
      border: Border.symmetric(
        horizontal: BorderSide(color: color.withValues(alpha: 0.25)),
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        child,
      ],
    ),
  );
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.index,
    required this.question,
    required this.selectedAnswer,
    required this.onSelected,
  });
  final int index;
  final QuizQuestionModel question;
  final String? selectedAnswer;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(
        color: selectedAnswer != null
            ? AppColors.primary.withValues(alpha: 0.28)
            : AppColors.primary.withValues(alpha: 0.10),
      ),
      boxShadow: [
        BoxShadow(
          color: AppColors.black.withValues(alpha: 0.04),
          blurRadius: 18,
          offset: const Offset(0, 10),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.18)),
              ),
              alignment: Alignment.center,
              child: Text(
                '$index',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: AppColors.primary,
                    ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                question.questionText,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                      color: AppColors.textPrimary,
                    ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...question.options.map((entry) {
          final isSelected = selectedAnswer == entry.key;
          final tone = isSelected ? AppColors.primary : AppColors.textSecondary;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              onTap: () => onSelected(entry.key),
              borderRadius: BorderRadius.circular(18),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primary.withValues(alpha: 0.08)
                      : AppColors.surfaceVariant.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.primary.withValues(alpha: 0.55)
                        : AppColors.primary.withValues(alpha: 0.10),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.primary : AppColors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.primary.withValues(alpha: 0.16),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        entry.key,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w900,
                              color:
                                  isSelected ? AppColors.white : AppColors.primary,
                            ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        entry.value,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: isSelected
                                  ? AppColors.textPrimary
                                  : AppColors.textSecondary,
                              height: 1.25,
                              fontWeight:
                                  isSelected ? FontWeight.w700 : FontWeight.w500,
                            ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Icon(
                      isSelected
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      color: tone.withValues(alpha: isSelected ? 1 : 0.65),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    ),
  );
}
