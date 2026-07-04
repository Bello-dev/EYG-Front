import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../model/training_models.dart';
import '../training_tokens.dart';
import 'exam_sound_service.dart';
import 'final_exam_animations.dart';
import 'final_exam_constants.dart';
import 'final_exam_logic.dart';

class FinalExamQuestionScreen extends StatefulWidget {
  const FinalExamQuestionScreen({
    super.key,
    required this.questions,
    required this.questionIndex,
    required this.answers,
    required this.questionSeconds,
    required this.onAnswer,
    required this.onTimeoutContinue,
    required this.soundPlayer,
    this.timeoutAdvanceDelay = FinalExamConstants.timeoutMessageDuration,
  });

  final List<QuizQuestionModel> questions;
  final int questionIndex;
  final Map<String, String> answers;
  final int questionSeconds;
  final void Function(String questionId, String option) onAnswer;
  final VoidCallback onTimeoutContinue;
  final ExamSoundPlayer soundPlayer;
  final Duration timeoutAdvanceDelay;

  @override
  State<FinalExamQuestionScreen> createState() =>
      _FinalExamQuestionScreenState();
}

class _FinalExamQuestionScreenState extends State<FinalExamQuestionScreen>
    with TickerProviderStateMixin {
  Timer? _timeoutAdvanceTimer;
  int _secondsLeft = 0;
  String? _lockedChoice;
  bool _showTimeout = false;
  bool _isAdvancing = false;
  AnimationController? _urgencyController;
  AnimationController? _countdownController;

  QuizQuestionModel get _question => widget.questions[widget.questionIndex];

  bool get _urgent => _secondsLeft <= 8 && !_showTimeout && _lockedChoice == null;

  void _ensureUrgencyController() {
    if (_urgencyController != null) return;
    _urgencyController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  void _syncUrgencyPulse() {
    _ensureUrgencyController();
    if (_urgent) {
      if (!_urgencyController!.isAnimating) {
        unawaited(_urgencyController!.repeat(reverse: true));
      }
    } else {
      _urgencyController?.stop();
      _urgencyController?.value = 0;
    }
  }

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void reassemble() {
    super.reassemble();
    _ensureUrgencyController();
  }

  @override
  void didUpdateWidget(covariant FinalExamQuestionScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.questionIndex != widget.questionIndex) {
      _stopCountdown();
      _timeoutAdvanceTimer?.cancel();
      _lockedChoice = null;
      _showTimeout = false;
      _isAdvancing = false;
      _startTimer();
    }
  }

  void _stopCountdown() {
    _countdownController?.removeListener(_onCountdownTick);
    _countdownController?.dispose();
    _countdownController = null;
  }

  @override
  void dispose() {
    _stopCountdown();
    _timeoutAdvanceTimer?.cancel();
    _urgencyController?.dispose();
    _urgencyController = null;
    super.dispose();
  }

  void _startTimer() {
    _stopCountdown();
    _secondsLeft = widget.questionSeconds;

    if (widget.questionSeconds <= 0) {
      _handleTimeout();
      return;
    }

    _countdownController = AnimationController(
      vsync: this,
      duration: Duration(seconds: widget.questionSeconds),
    )..addListener(_onCountdownTick);

    _countdownController!.forward();
  }

  void _onCountdownTick() {
    if (!mounted || _lockedChoice != null || _showTimeout) return;

    final controller = _countdownController;
    if (controller == null) return;

    if (controller.status == AnimationStatus.completed) {
      controller.removeListener(_onCountdownTick);
      _handleTimeout();
      return;
    }

    final remainingRatio = (1.0 - controller.value).clamp(0.0, 1.0);
    final nextSeconds = (remainingRatio * widget.questionSeconds)
        .ceil()
        .clamp(0, widget.questionSeconds);

    if (nextSeconds == _secondsLeft) return;

    if (nextSeconds < _secondsLeft && nextSeconds > 0) {
      unawaited(widget.soundPlayer.play(ExamSound.timerTick));
    }

    setState(() => _secondsLeft = nextSeconds);
    _syncUrgencyPulse();
  }

  void _handleTimeout() {
    if (_showTimeout || _isAdvancing) return;
    unawaited(widget.soundPlayer.play(ExamSound.timeUp));
    _urgencyController?.stop();
    setState(() => _showTimeout = true);
    _timeoutAdvanceTimer?.cancel();
    _timeoutAdvanceTimer = Timer(widget.timeoutAdvanceDelay, () {
      if (!mounted || _isAdvancing) return;
      setState(() => _isAdvancing = true);
      widget.onTimeoutContinue();
    });
  }

  Future<void> _selectOption(String option) async {
    if (_lockedChoice != null || _showTimeout || _isAdvancing) return;
    unawaited(widget.soundPlayer.play(ExamSound.answerSelected));
    _stopCountdown();
    _urgencyController?.stop();
    setState(() {
      _lockedChoice = option;
      _isAdvancing = true;
    });
    await Future<void>.delayed(FinalExamConstants.answerAdvanceDelay);
    if (!mounted) return;
    widget.onAnswer(_question.id, option);
  }

  @override
  Widget build(BuildContext context) {
    _ensureUrgencyController();
    _syncUrgencyPulse();

    final total = widget.questions.length;
    final progress = examProgressRatio(widget.questionIndex + 1, total);
    final countdown = _countdownController;
    final timerRatio = countdown != null
        ? (1.0 - countdown.value).clamp(0.0, 1.0)
        : widget.questionSeconds <= 0
            ? 0.0
            : (_secondsLeft / widget.questionSeconds).clamp(0.0, 1.0);
    final timerColor =
        _urgent ? AppColors.empowerment : AppColors.equality;

    return Stack(
      fit: StackFit.expand,
      children: [
        Column(
          children: [
            _ExamQuestionHeader(
              current: widget.questionIndex + 1,
              total: total,
              progress: progress,
              secondsLeft: _secondsLeft,
              timerRatio: timerRatio,
              timerColor: timerColor,
              urgent: _urgent,
              urgencyPulse: _urgencyController!,
            ),
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.background,
                      AppColors.surfaceTint.withValues(alpha: 0.55),
                      AppColors.backgroundWarm,
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: SelectionContainer.disabled(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
                    child: finalExamSwitcher(
                      switchKey: _question.id,
                      duration: FinalExamConstants.questionTransition,
                      questionMode: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          FinalExamStaggerReveal(
                            delay: Duration.zero,
                            child: _QuestionPromptCard(
                              questionText: _question.questionText,
                              index: widget.questionIndex + 1,
                            ),
                          ),
                          const SizedBox(height: 16),
                          ..._question.options.asMap().entries.map((entry) {
                            final optionIndex = entry.key;
                            final option = entry.value;
                            final isSelected = _lockedChoice == option.key;
                            final isDisabled = _lockedChoice != null &&
                                    !isSelected ||
                                _showTimeout;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: FinalExamStaggerReveal(
                                delay: FinalExamConstants.optionStaggerStep *
                                    (optionIndex + 1),
                                offset: const Offset(0, 0.08),
                                child: _OptionTile(
                                  letter: option.key,
                                  label: option.value,
                                  index: optionIndex,
                                  isSelected: isSelected,
                                  isDisabled: isDisabled,
                                  onTap: isDisabled
                                      ? null
                                      : () =>
                                          unawaited(_selectOption(option.key)),
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        if (_showTimeout)
          _TimeoutOverlay(
            onDismiss: null,
          ),
      ],
    );
  }
}

class _ExamQuestionHeader extends StatelessWidget {
  const _ExamQuestionHeader({
    required this.current,
    required this.total,
    required this.progress,
    required this.secondsLeft,
    required this.timerRatio,
    required this.timerColor,
    required this.urgent,
    required this.urgencyPulse,
  });

  final int current;
  final int total;
  final double progress;
  final int secondsLeft;
  final double timerRatio;
  final Color timerColor;
  final bool urgent;
  final Animation<double> urgencyPulse;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      decoration: BoxDecoration(
        gradient: TrainingTokens.inkGradient(intensity: 0.98),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDeep.withValues(alpha: 0.28),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr(
                        'training.final_exam.flow.question_progress',
                        namedArgs: {
                          'current': '$current',
                          'total': '$total',
                        },
                      ),
                      style: AppTextStyles.titleMedium.copyWith(
                        color: AppColors.white,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      tr('training.final_exam.flow.exam_live_label'),
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.equality.withValues(alpha: 0.92),
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
              ),
              _TimerRing(
                ratio: timerRatio,
                secondsLeft: secondsLeft,
                color: timerColor,
                urgent: urgent,
                urgencyPulse: urgencyPulse,
              ),
            ],
          ),
          const SizedBox(height: 14),
          _SegmentProgressBar(
            current: current,
            total: total,
            progress: progress,
          ),
        ],
      ),
    );
  }
}

class _SegmentProgressBar extends StatelessWidget {
  const _SegmentProgressBar({
    required this.current,
    required this.total,
    required this.progress,
  });

  final int current;
  final int total;
  final double progress;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(TrainingTokens.radiusPill),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: progress),
            duration: const Duration(milliseconds: 520),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => LinearProgressIndicator(
              value: value,
              minHeight: 9,
              backgroundColor: AppColors.white.withValues(alpha: 0.12),
              valueColor: AlwaysStoppedAnimation<Color>(
                AppColors.equality.withValues(alpha: 0.95),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: List.generate(total, (index) {
            final step = index + 1;
            final done = step < current;
            final active = step == current;
            return Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 340),
                curve: Curves.easeOutCubic,
                margin: EdgeInsets.only(right: index < total - 1 ? 5 : 0),
                height: 4,
                decoration: BoxDecoration(
                  color: done
                      ? AppColors.impact.withValues(alpha: 0.85)
                      : active
                          ? AppColors.equality
                          : AppColors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(TrainingTokens.radiusPill),
                  boxShadow: active
                      ? [
                          BoxShadow(
                            color: AppColors.equality.withValues(alpha: 0.45),
                            blurRadius: 8,
                          ),
                        ]
                      : null,
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _QuestionPromptCard extends StatelessWidget {
  const _QuestionPromptCard({
    required this.questionText,
    required this.index,
  });

  final String questionText;
  final int index;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
      decoration: TrainingTokens.editorialCardDecoration(
        backgroundColor: AppColors.surface,
      ).copyWith(
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.08),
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
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.equality.withValues(alpha: 0.22),
                      AppColors.primary.withValues(alpha: 0.12),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(TrainingTokens.radiusPill),
                ),
                child: Text(
                  'Q$index',
                  style: AppTextStyles.labelLarge.copyWith(
                    color: AppColors.primaryDeep,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              const Spacer(),
              Icon(
                Icons.auto_awesome_rounded,
                size: 18,
                color: AppColors.equality.withValues(alpha: 0.85),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            questionText,
            style: AppTextStyles.headlineSmall.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w800,
              height: 1.18,
              letterSpacing: -0.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _TimerRing extends StatelessWidget {
  const _TimerRing({
    required this.ratio,
    required this.secondsLeft,
    required this.color,
    required this.urgent,
    required this.urgencyPulse,
  });

  final double ratio;
  final int secondsLeft;
  final Color color;
  final bool urgent;
  final Animation<double> urgencyPulse;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: urgencyPulse,
      builder: (context, child) {
        final glow = urgent ? 0.35 + urgencyPulse.value * 0.35 : 0.0;
        return Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: glow > 0
                ? [
                    BoxShadow(
                      color: AppColors.empowerment.withValues(alpha: glow),
                      blurRadius: 16 + urgencyPulse.value * 8,
                      spreadRadius: 1,
                    ),
                  ]
                : null,
          ),
          child: child,
        );
      },
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 58,
            height: 58,
            child: CircularProgressIndicator(
              value: ratio,
              strokeWidth: 4.5,
              strokeCap: StrokeCap.round,
              backgroundColor: AppColors.white.withValues(alpha: 0.14),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          Text(
            '$secondsLeft',
            style: AppTextStyles.titleSmall.copyWith(
              color: AppColors.white,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _OptionTile extends StatefulWidget {
  const _OptionTile({
    required this.letter,
    required this.label,
    required this.index,
    required this.isSelected,
    required this.isDisabled,
    this.onTap,
  });

  final String letter;
  final String label;
  final int index;
  final bool isSelected;
  final bool isDisabled;
  final VoidCallback? onTap;

  @override
  State<_OptionTile> createState() => _OptionTileState();
}

class _OptionTileState extends State<_OptionTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final accent = _optionAccent(widget.index);
    final borderColor = widget.isSelected
        ? accent.withValues(alpha: 0.65)
        : AppColors.primary.withValues(alpha: 0.1);
    final bg = widget.isSelected
        ? Color.lerp(AppColors.surface, accent, 0.08)!
        : AppColors.surface;

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 240),
      opacity: widget.isDisabled ? 0.42 : 1,
      child: AnimatedScale(
        scale: _pressed ? 0.985 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            onTapDown: widget.onTap == null
                ? null
                : (_) => setState(() => _pressed = true),
            onTapUp: widget.onTap == null
                ? null
                : (_) => setState(() => _pressed = false),
            onTapCancel: widget.onTap == null
                ? null
                : () => setState(() => _pressed = false),
            borderRadius: BorderRadius.circular(22),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: borderColor, width: widget.isSelected ? 1.6 : 1),
                boxShadow: [
                  BoxShadow(
                    color: widget.isSelected
                        ? accent.withValues(alpha: 0.18)
                        : AppColors.black.withValues(alpha: 0.04),
                    blurRadius: widget.isSelected ? 18 : 10,
                    offset: Offset(0, widget.isSelected ? 8 : 4),
                  ),
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 280),
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: widget.isSelected
                          ? LinearGradient(
                              colors: [accent, AppColors.primary],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            )
                          : null,
                      color: widget.isSelected ? null : AppColors.white,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: widget.isSelected
                            ? accent
                            : AppColors.primary.withValues(alpha: 0.18),
                      ),
                    ),
                    child: Text(
                      widget.letter,
                      style: AppTextStyles.labelLarge.copyWith(
                        fontWeight: FontWeight.w900,
                        color:
                            widget.isSelected ? AppColors.white : AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        widget.label,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: widget.isSelected
                              ? AppColors.textPrimary
                              : AppColors.textSecondary,
                          fontWeight:
                              widget.isSelected ? FontWeight.w700 : FontWeight.w500,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: widget.isSelected
                        ? Icon(
                            Icons.check_circle_rounded,
                            key: const ValueKey('check'),
                            color: accent,
                          )
                        : Icon(
                            Icons.chevron_right_rounded,
                            key: const ValueKey('chevron'),
                            color: AppColors.primary.withValues(alpha: 0.28),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Color _optionAccent(int index) {
    const accents = [
      AppColors.primary,
      AppColors.equality,
      AppColors.integrity,
      AppColors.impact,
    ];
    return accents[index % accents.length];
  }
}

class _TimeoutOverlay extends StatelessWidget {
  const _TimeoutOverlay({this.onDismiss});

  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
        builder: (context, value, child) => Opacity(
          opacity: value,
          child: child,
        ),
        child: ColoredBox(
          color: AppColors.primaryDeep.withValues(alpha: 0.78),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: FinalExamScaleIn(
                child: Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(maxWidth: 400),
                  padding: const EdgeInsets.all(24),
                  decoration: TrainingTokens.editorialCardDecoration(
                    backgroundColor: AppColors.surface,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.empowerment.withValues(alpha: 0.12),
                        ),
                        child: const Icon(
                          Icons.timer_off_rounded,
                          size: 34,
                          color: AppColors.empowerment,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        tr('training.final_exam.flow.timeout_title'),
                        textAlign: TextAlign.center,
                        style: AppTextStyles.headlineSmall.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        tr('training.final_exam.flow.timeout_body'),
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
