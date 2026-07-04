import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../model/training_models.dart';
import '../../providers/training_provider.dart';
import 'exam_screen_guard_scope.dart';
import 'exam_sound_service.dart';
import 'final_exam_constants.dart';
import 'final_exam_logic.dart';
import 'final_exam_onboarding.dart';
import 'final_exam_question_screen.dart';
import 'final_exam_result_screen.dart';

class FinalExamFlow extends ConsumerStatefulWidget {
  const FinalExamFlow({
    super.key,
    required this.courseId,
    required this.quiz,
    this.questionSeconds = FinalExamConstants.questionSeconds,
    this.soundPlayer,
  });

  final String courseId;
  final QuizModel quiz;
  final int questionSeconds;
  final ExamSoundPlayer? soundPlayer;

  @override
  ConsumerState<FinalExamFlow> createState() => _FinalExamFlowState();
}

class _FinalExamFlowState extends ConsumerState<FinalExamFlow> {
  FinalExamPhase _phase = FinalExamPhase.onboarding;
  int _questionIndex = 0;
  final Map<String, String> _answers = {};
  QuizAttemptModel? _attempt;
  List<QuizQuestionModel> _examQuestions = const [];
  late final ExamSoundPlayer _sounds;
  late final bool _ownsSoundService;

  @override
  void initState() {
    super.initState();
    if (widget.soundPlayer != null) {
      _sounds = widget.soundPlayer!;
      _ownsSoundService = false;
    } else {
      _sounds = ExamSoundService();
      _ownsSoundService = true;
    }
  }

  List<QuizQuestionModel> get _questions => _examQuestions.isNotEmpty
      ? _examQuestions
      : widget.quiz.questions;

  bool get _guardEnabled =>
      _phase == FinalExamPhase.questions ||
      _phase == FinalExamPhase.submitting;

  @override
  void dispose() {
    if (_ownsSoundService) {
      unawaited(_sounds.dispose());
    }
    super.dispose();
  }

  void _startExam() {
    unawaited(_sounds.prepare());
    setState(() {
      _examQuestions = shuffledExamQuestions(widget.quiz.questions);
      _phase = FinalExamPhase.questions;
      _questionIndex = 0;
      _answers.clear();
      _attempt = null;
    });
  }

  List<FinalExamOnboardingStep> _buildOnboardingSteps() {
    final count = '${widget.quiz.questions.length}';
    final min = '${widget.quiz.minPassScore}';

    return [
      const FinalExamOnboardingStep(
        icon: Icons.celebration_rounded,
        titleKey: 'training.final_exam.flow.congrats_title',
        bodyKey: 'training.final_exam.flow.congrats_body',
        accent: AppColors.equality,
      ),
      FinalExamOnboardingStep(
        icon: Icons.format_list_numbered_rounded,
        titleKey: 'training.final_exam.flow.format_title',
        bodyKey: 'training.final_exam.flow.format_body',
        accent: AppColors.integrity,
        namedArgs: {'count': count, 'min': min},
      ),
      const FinalExamOnboardingStep(
        icon: Icons.local_fire_department_rounded,
        titleKey: 'training.final_exam.flow.difficulty_title',
        bodyKey: 'training.final_exam.flow.difficulty_body',
        accent: AppColors.empowerment,
      ),
      const FinalExamOnboardingStep(
        icon: Icons.lightbulb_rounded,
        titleKey: 'training.final_exam.flow.tips_title',
        bodyKey: 'training.final_exam.flow.tips_body',
        accent: AppColors.equality,
      ),
      const FinalExamOnboardingStep(
        icon: Icons.rule_rounded,
        titleKey: 'training.final_exam.flow.rules_title',
        bodyKey: 'training.final_exam.flow.rules_body',
        accent: AppColors.primary,
      ),
      const FinalExamOnboardingStep(
        icon: Icons.rocket_launch_rounded,
        titleKey: 'training.final_exam.flow.ready_title',
        bodyKey: 'training.final_exam.flow.ready_body',
        accent: AppColors.impact,
      ),
    ];
  }

  void _recordAnswer(String questionId, String option) {
    _answers[questionId] = option;
    _advanceOrSubmit();
  }

  void _recordTimeout() {
    _advanceOrSubmit();
  }

  void _advanceOrSubmit() {
    final next = nextQuestionIndex(_questionIndex, _questions.length);
    if (next == null) {
      unawaited(_submit());
      return;
    }
    setState(() => _questionIndex = next);
  }

  Future<void> _submit() async {
    setState(() => _phase = FinalExamPhase.submitting);

    final result = await ref
        .read(trainingProvider.notifier)
        .submitFinalQuiz(courseId: widget.courseId, answers: _answers);

    if (!mounted) return;

    if (result == null) {
      setState(() => _phase = FinalExamPhase.questions);
      return;
    }

    setState(() {
      _attempt = result;
      _phase = FinalExamPhase.result;
    });
    unawaited(_sounds.play(ExamSound.examComplete));
  }

  void _retry() {
    ref.read(trainingProvider.notifier).clearQuizResult();
    setState(() {
      _phase = FinalExamPhase.onboarding;
      _questionIndex = 0;
      _answers.clear();
      _attempt = null;
      _examQuestions = const [];
    });
  }

  @override
  Widget build(BuildContext context) {
    final inExam = _phase == FinalExamPhase.questions ||
        _phase == FinalExamPhase.submitting;

    return ExamScreenGuardScope(
      enabled: _guardEnabled,
      child: PopScope(
        canPop: !inExam,
        child: Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: Text(tr('training.final_exam.title')),
            backgroundColor: AppColors.background,
            automaticallyImplyLeading: !inExam,
          ),
          body: switch (_phase) {
            FinalExamPhase.onboarding => FinalExamOnboarding(
                steps: _buildOnboardingSteps(),
                onStart: _startExam,
              ),
            FinalExamPhase.questions => FinalExamQuestionScreen(
                key: ValueKey('q-$_questionIndex'),
                questions: _questions,
                questionIndex: _questionIndex,
                answers: _answers,
                questionSeconds: questionDurationSeconds(
                  _questions[_questionIndex],
                ),
                soundPlayer: _sounds,
                onAnswer: _recordAnswer,
                onTimeoutContinue: _recordTimeout,
              ),
            FinalExamPhase.submitting => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    Text(
                      tr('training.final_exam.flow.submitting'),
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            FinalExamPhase.result => FinalExamResultScreen(
                attempt: _attempt!,
                minPassScore: widget.quiz.minPassScore,
                soundPlayer: _sounds,
                onRetry: _retry,
              ),
          },
        ),
      ),
    );
  }
}
