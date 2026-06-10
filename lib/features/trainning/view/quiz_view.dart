import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/shimmer/shimmer_skeletons.dart';
import '../model/training_models.dart';
import '../providers/training_provider.dart';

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
        title: Text(section?.title ?? 'Section Quiz'),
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
      return const EmptyStateWidget(
        title: 'Final Quiz',
        subtitle: 'Open the course again to refresh final unlock status.',
        icon: Icons.workspace_premium_outlined,
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Final Quiz'),
        backgroundColor: AppColors.background,
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SummaryCard(
                    title: 'Final quiz status',
                    icon: Icons.workspace_premium_rounded,
                    color: unlock.canUnlock
                        ? AppColors.success
                        : AppColors.warning,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          unlock.canUnlock
                              ? 'Unlocked and ready.'
                              : 'Still locked.',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          unlock.unlockReason ?? 'All requirements are met.',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Global progress: ${unlock.globalProgressPercent.toStringAsFixed(0)}%',
                        ),
                        Text(
                          'Minimum required: ${unlock.minRequired.toStringAsFixed(0)}%',
                        ),
                        Text(
                          unlock.allSectionQuizzesPassed
                              ? 'All section quizzes passed.'
                              : 'One or more section quizzes are still pending.',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (state.courseCompleted) ...[
                    _SummaryCard(
                      title: 'Course completed',
                      icon: Icons.verified_rounded,
                      color: AppColors.success,
                      child: Text(
                        'Final score: ${state.finalCourseScore ?? state.lastQuizAttempt?.scorePercent ?? 0}%',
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
                      label: const Text('Open certificate'),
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
                            const Text(
                              'Final quiz questions are loading or unavailable yet.',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Pull to refresh by reopening the screen once the unlock checks complete.',
                              style: TextStyle(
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
                                  const Text(
                                    'Final Quiz',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 16,
                                    ),
                                  ),
                                  Text(
                                    'Answer all ${questions.length} questions to unlock certification.',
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
                    label: const Text('Back to Course'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      minimumSize: const Size.fromHeight(52),
                    ),
                  ),
                ],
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
                    state.isLoading ? 'Submitting...' : 'Submit Final Quiz',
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
      return const EmptyStateWidget(
        title: 'Section Quiz',
        subtitle: 'Select a section from the course detail view.',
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
      return const EmptyStateWidget(
        title: 'No Quiz Available',
        subtitle: 'This section does not have quiz questions yet.',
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
          padding: const EdgeInsets.all(16),
          color: Colors.white,
          child: Row(
            children: [
              const Icon(Icons.quiz_rounded, color: AppColors.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_answers.length} of ${questions.length} answered',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(
                      value: questions.isEmpty
                          ? 0
                          : _answers.length / questions.length,
                      borderRadius: BorderRadius.circular(4),
                      backgroundColor: Colors.grey.shade200,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),

        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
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

        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton.icon(
              onPressed: _answers.length == questions.length && !state.isLoading
                  ? () => _submitSectionQuiz(section)
                  : null,
              icon: state.isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.send_rounded),
              label: Text(
                state.isLoading
                    ? 'Submitting…'
                    : 'Submit Section Quiz (${_answers.length}/${questions.length})',
              ),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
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

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SummaryCard(
            title: attempt.passed ? 'Section passed' : 'Section failed',
            icon: attempt.passed
                ? Icons.celebration_rounded
                : Icons.replay_rounded,
            color: attempt.passed ? AppColors.success : AppColors.warning,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Score: ${attempt.scorePercent}%',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  attempt.passed
                      ? 'You passed this section quiz.'
                      : 'You need at least ${section.quiz?.minPassScore ?? course.minPassScore}% to pass this section quiz.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Your answers',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          ...questions.map((question) {
            final selectedAnswer = attempt.answers[question.id] ?? 'No answer';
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
                    Text('Your response: $selectedAnswer'),
                  ],
                ),
              ),
            );
          }),
          if (!attempt.passed)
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
                'Please revise the different modules in this section, then come back and try again.',
                style: TextStyle(
                  color: AppColors.warning,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          const SizedBox(height: 12),
          if (!attempt.passed)
            OutlinedButton.icon(
              onPressed: () {
                setState(_answers.clear);
                ref.read(trainingProvider.notifier).clearQuizResult();
              },
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry section quiz'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
            ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: () => context.pop(),
            icon: const Icon(Icons.arrow_back_rounded),
            label: const Text('Back to Course'),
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
              label: const Text('Open certificate'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.success,
                minimumSize: const Size.fromHeight(48),
              ),
            ),
          ],
        ],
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
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: color.withValues(alpha: 0.25)),
      boxShadow: [
        BoxShadow(
          color: color.withValues(alpha: 0.07),
          blurRadius: 24,
          offset: const Offset(0, 12),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 10),
            Text(
              title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: color,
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
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 16),
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(
        color: selectedAnswer != null
            ? AppColors.primary.withValues(alpha: 0.3)
            : Colors.grey.shade200,
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Question header
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: Text(
                  '$index',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  question.questionText,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    height: 1.4,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Options
          ...question.options.map((entry) {
            final isSelected = selectedAnswer == entry.key;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                onTap: () => onSelected(entry.key),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primary.withValues(alpha: 0.08)
                        : Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.primary
                          : Colors.grey.shade300,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isSelected
                              ? AppColors.primary
                              : Colors.grey.shade200,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          entry.key,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? Colors.white
                                : Colors.grey.shade600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          entry.value,
                          style: TextStyle(
                            fontSize: 14,
                            color: isSelected
                                ? AppColors.primary
                                : Colors.grey.shade800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    ),
  );
}
