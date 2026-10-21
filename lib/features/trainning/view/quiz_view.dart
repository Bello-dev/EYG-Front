import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:omundu/core/neo/neo_page.dart';

import '../../../core/di/current_user_provider.dart';
import '../../../core/layout/responsive.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/shimmer/shimmer_skeletons.dart';
import '../model/training_models.dart';
import '../providers/training_provider.dart';
import '../services/section_quiz_draft_store.dart';
import '../ui/final_exam/final_exam_flow.dart';
import '../ui/final_exam_copy.dart';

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
  final _draftStore = const SectionQuizDraftStore();
  QuizModel? _finalQuiz;
  bool _finalQuizLoading = false;
  int _currentQuestionIndex = 0;
  bool _answerLocked = false;
  bool _draftLoaded = false;
  bool _submittingSectionQuiz = false;
  String? _draftUserId;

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

      final section = _findSection(
        ref.read(trainingProvider).selectedCourse,
        resolvedSectionId,
      );
      if (section?.quiz != null) {
        await _restoreDraft(section!);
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
      backgroundColor: const Color(0xFFF5F0E6),
      appBar: NeoAppBar(
        eyebrow: tr('formation_map.eyebrow'),
        title: Text(section?.title ?? tr('training.quiz_section_fallback')),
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

  String _questionFingerprint(List<QuizQuestionModel> questions) => questions
      .map(
        (question) => [
          question.id,
          question.questionText,
          question.optionA,
          question.optionB,
          question.optionC,
          question.optionD,
        ].join('\u001f'),
      )
      .join('\u001e');

  Future<void> _restoreDraft(SectionModel section) async {
    final quiz = section.quiz;
    if (quiz == null) return;
    try {
      final user = await ref.read(currentUserProvider.future);
      if (!mounted || user == null || user.id.isEmpty) {
        if (mounted) setState(() => _draftLoaded = true);
        return;
      }

      final questions = quiz.questions;
      final draft = await _draftStore.read(
        userId: user.id,
        courseId: widget.courseId,
        sectionId: section.id,
        quizId: quiz.id,
        questionFingerprint: _questionFingerprint(questions),
      );
      if (!mounted) return;

      setState(() {
        _draftUserId = user.id;
        _answers
          ..clear()
          ..addAll(draft?.answers ?? const {});
        _currentQuestionIndex = (draft?.questionIndex ?? _answers.length).clamp(
          0,
          questions.length,
        );
        _draftLoaded = true;
      });
    } catch (_) {
      if (mounted) setState(() => _draftLoaded = true);
    }
  }

  Future<void> _saveDraft(SectionModel section, int questionIndex) async {
    final quiz = section.quiz;
    final userId = _draftUserId;
    if (quiz == null || userId == null || userId.isEmpty) return;
    try {
      await _draftStore.write(
        userId: userId,
        courseId: widget.courseId,
        sectionId: section.id,
        quizId: quiz.id,
        draft: SectionQuizDraft(
          questionFingerprint: _questionFingerprint(quiz.questions),
          answers: Map<String, String>.from(_answers),
          questionIndex: questionIndex,
        ),
      );
    } catch (_) {
      // A temporary storage failure must not block a learner from continuing.
    }
  }

  Future<void> _clearDraft(SectionModel section) async {
    final quiz = section.quiz;
    final userId = _draftUserId;
    if (quiz == null || userId == null || userId.isEmpty) return;
    try {
      await _draftStore.clear(
        userId: userId,
        courseId: widget.courseId,
        sectionId: section.id,
        quizId: quiz.id,
      );
    } catch (_) {
      // The next successful quiz submission overwrites this stale local state.
    }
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
        title: tr('training.final_exam.title'),
        subtitle: tr('training.quiz_final_empty_subtitle'),
        icon: Icons.workspace_premium_outlined,
      );
    }

    if (state.courseCompleted) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: NeoAppBar(
          eyebrow: tr('formation_map.eyebrow'),
          title: Text(tr('training.final_exam.title')),
        ),
        body: SingleChildScrollView(
          padding: EdgeInsets.zero,
          child: ResponsiveWidthLimiter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                const SizedBox(height: 16),
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: context.pageHorizontalPadding,
                  ),
                  child: FilledButton.icon(
                    onPressed: () => context.push(RoutePaths.certificates),
                    icon: const Icon(Icons.download_rounded),
                    label: Text(tr('training.open_certificate')),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.success,
                      minimumSize: const Size.fromHeight(52),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (!unlock.canUnlock) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: NeoAppBar(
          eyebrow: tr('formation_map.eyebrow'),
          title: Text(tr('training.final_exam.title')),
        ),
        body: SingleChildScrollView(
          padding: EdgeInsets.zero,
          child: ResponsiveWidthLimiter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SummaryCard(
                  title: tr('training.quiz_final_status'),
                  icon: Icons.workspace_premium_rounded,
                  color: AppColors.warning,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('training.quiz_still_locked'),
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
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: context.pageHorizontalPadding,
                  ),
                  child: FilledButton.icon(
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                    label: Text(tr('training.quiz_back_to_course')),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      minimumSize: const Size.fromHeight(52),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_finalQuizLoading) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: NeoAppBar(
          eyebrow: tr('formation_map.eyebrow'),
          title: Text(tr('training.final_exam.title')),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (questions.isEmpty) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: NeoAppBar(
          eyebrow: tr('formation_map.eyebrow'),
          title: Text(tr('training.final_exam.title')),
        ),
        body: Padding(
          padding: EdgeInsets.all(context.pageHorizontalPadding),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE5EAF2), width: 2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  tr('training.quiz_questions_unavailable'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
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
          ),
        ),
      );
    }

    return FinalExamFlow(courseId: widget.courseId, quiz: quiz!);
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

    if (!_draftLoaded) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_currentQuestionIndex >= questions.length) {
      return _buildSubmittingBody(section);
    }

    final question = questions[_currentQuestionIndex];

    return Column(
      children: [
        if (state.errorMessage != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: _QuizErrorBanner(message: state.errorMessage!),
          ),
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
                          'answered': '${_currentQuestionIndex + 1}',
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
                    '${(((_currentQuestionIndex + 1) / questions.length) * 100).toStringAsFixed(0)}%',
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
                  value: questions.isEmpty
                      ? 0
                      : (_currentQuestionIndex + 1) / questions.length,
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
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              context.pageHorizontalPadding,
              20,
              context.pageHorizontalPadding,
              28,
            ),
            children: [
              _QuestionCard(
                index: _currentQuestionIndex + 1,
                question: question,
                selectedAnswer: _answers[question.id],
                locked: _answerLocked,
                onSelected: (answer) => _selectSectionAnswer(
                  section: section,
                  question: question,
                  answer: answer,
                  totalQuestions: questions.length,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                tr('training.quiz_auto_advance_hint'),
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSubmittingBody(SectionModel section) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_submittingSectionQuiz) const CircularProgressIndicator(),
          if (_submittingSectionQuiz) const SizedBox(height: 16),
          Text(
            _submittingSectionQuiz
                ? tr('training.quiz_submitting_ellipsis')
                : tr('training.quiz_submission_retry'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (!_submittingSectionQuiz) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => _submitSectionQuiz(section),
              icon: const Icon(Icons.refresh_rounded),
              label: Text(tr('training.quiz_retry_submission')),
            ),
          ],
        ],
      ),
    ),
  );

  Future<void> _selectSectionAnswer({
    required SectionModel section,
    required QuizQuestionModel question,
    required String answer,
    required int totalQuestions,
  }) async {
    if (_answerLocked || _submittingSectionQuiz) return;
    setState(() {
      _answerLocked = true;
      _answers[question.id] = answer;
    });

    final nextIndex = _currentQuestionIndex + 1;
    await _saveDraft(section, nextIndex);
    await Future<void>.delayed(const Duration(milliseconds: 420));
    if (!mounted) return;

    if (nextIndex >= totalQuestions) {
      setState(() {
        _currentQuestionIndex = nextIndex;
        _answerLocked = false;
      });
      await _submitSectionQuiz(section);
      return;
    }

    setState(() {
      _currentQuestionIndex = nextIndex;
      _answerLocked = false;
    });
  }

  Widget _buildSectionResult(
    TrainingState state,
    CourseModel course,
    SectionModel section,
    List<QuizQuestionModel> questions,
  ) {
    final attempt = state.lastQuizAttempt!;
    final isPending = attempt.pendingSync;
    final nextSection = _nextSection(course, section.id);
    final finalQuizReady =
        state.finalUnlockResult?.canUnlock == true ||
        state.progress?.finalQuizUnlocked == true;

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
                  border: Border.all(color: const Color(0xFFE5EAF2), width: 2),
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
                  unawaited(_clearDraft(section));
                  setState(() {
                    _answers.clear();
                    _currentQuestionIndex = 0;
                    _answerLocked = false;
                    _draftLoaded = true;
                  });
                  ref.read(trainingProvider.notifier).clearQuizResult();
                },
                icon: const Icon(Icons.refresh_rounded),
                label: Text(tr('training.quiz_retry_button')),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
            const SizedBox(height: 10),
            if (!isPending && attempt.passed)
              FilledButton.icon(
                onPressed: () => _continueAfterSection(
                  course: course,
                  nextSection: nextSection,
                  finalQuizReady: finalQuizReady,
                ),
                icon: Icon(
                  nextSection == null && finalQuizReady
                      ? Icons.workspace_premium_rounded
                      : Icons.arrow_forward_rounded,
                ),
                label: Text(
                  nextSection != null
                      ? tr('training.quiz_continue_next_section')
                      : finalQuizReady
                      ? tr('training.quiz_start_final_exam')
                      : tr('training.quiz_back_to_course'),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.success,
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
            if (!isPending && attempt.passed) const SizedBox(height: 10),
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
    if (quiz == null || _submittingSectionQuiz) {
      return;
    }

    setState(() => _submittingSectionQuiz = true);
    final attempt = await ref
        .read(trainingProvider.notifier)
        .submitSectionQuiz(
          courseId: widget.courseId,
          sectionId: section.id,
          quizId: quiz.id,
          answers: Map<String, String>.from(_answers),
        );
    if (attempt != null) {
      await _clearDraft(section);
    }
    if (mounted) setState(() => _submittingSectionQuiz = false);
  }

  SectionModel? _nextSection(CourseModel course, String sectionId) {
    final index = course.sections.indexWhere(
      (section) => section.id == sectionId,
    );
    if (index == -1 || index + 1 >= course.sections.length) return null;
    return course.sections[index + 1];
  }

  void _continueAfterSection({
    required CourseModel course,
    required SectionModel? nextSection,
    required bool finalQuizReady,
  }) {
    final next = nextSection;
    if (next != null) {
      if (next.modules.isNotEmpty) {
        final module = next.modules.first;
        context.push(
          RoutePaths.moduleDetailPath(course.id, module.id, sectionId: next.id),
        );
        return;
      }
      if (next.quiz != null) {
        context.push(RoutePaths.quizPath(course.id, sectionId: next.id));
        return;
      }
    }

    if (finalQuizReady) {
      context.push(RoutePaths.finalQuizPath(course.id));
      return;
    }
    context.pop();
  }
}

class _QuizErrorBanner extends StatelessWidget {
  const _QuizErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.error.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.error.withValues(alpha: 0.25)),
    ),
    child: Text(
      message,
      style: const TextStyle(
        color: AppColors.error,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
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
      color: const Color(0xFFFFFCF5),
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
    required this.locked,
    required this.onSelected,
  });
  final int index;
  final QuizQuestionModel question;
  final String? selectedAnswer;
  final bool locked;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(
        color: selectedAnswer != null
            ? const Color(0xFFBFDBFE)
            : const Color(0xFFE5EAF2),
        width: 2,
      ),
      boxShadow: const [
        BoxShadow(color: Color(0xFFC5D0E0), offset: Offset(0, 4)),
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
                border: Border.all(color: const Color(0xFFE5EAF2), width: 2),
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
              onTap: locked ? null : () => onSelected(entry.key),
              borderRadius: BorderRadius.circular(18),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primary.withValues(alpha: 0.08)
                      : AppColors.surfaceVariant.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.primary
                        : const Color(0xFFE5EAF2),
                    width: 2,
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
                              : const Color(0xFFE5EAF2),
                          width: 2,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        entry.key,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                          color: isSelected
                              ? AppColors.white
                              : AppColors.primary,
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
                          fontWeight: isSelected
                              ? FontWeight.w700
                              : FontWeight.w500,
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
