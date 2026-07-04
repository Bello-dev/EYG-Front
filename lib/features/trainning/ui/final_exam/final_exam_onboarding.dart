import 'dart:async';
import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../primary_cta_bar.dart';
import '../training_tokens.dart';
import 'final_exam_animations.dart';
import 'final_exam_constants.dart';

class FinalExamOnboardingStep {
  const FinalExamOnboardingStep({
    required this.icon,
    required this.titleKey,
    required this.bodyKey,
    required this.accent,
    this.namedArgs,
  });

  final IconData icon;
  final String titleKey;
  final String bodyKey;
  final Color accent;
  final Map<String, String>? namedArgs;
}

class FinalExamOnboarding extends StatefulWidget {
  const FinalExamOnboarding({
    super.key,
    required this.steps,
    required this.onStart,
  });

  final List<FinalExamOnboardingStep> steps;
  final VoidCallback onStart;

  @override
  State<FinalExamOnboarding> createState() => _FinalExamOnboardingState();
}

class _FinalExamOnboardingState extends State<FinalExamOnboarding>
    with SingleTickerProviderStateMixin {
  int _page = 0;
  AnimationController? _ambientController;

  AnimationController get _ambient => _ambientController!;

  void _ensureAmbientController() {
    if (_ambientController != null) return;
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )..repeat(reverse: true);
  }

  @override
  void initState() {
    super.initState();
    _ensureAmbientController();
  }

  @override
  void reassemble() {
    super.reassemble();
    _ensureAmbientController();
  }

  @override
  void dispose() {
    _ambientController?.dispose();
    _ambientController = null;
    super.dispose();
  }

  void _goNext() {
    if (_page >= widget.steps.length - 1) {
      widget.onStart();
      return;
    }
    setState(() => _page += 1);
  }

  @override
  Widget build(BuildContext context) {
    _ensureAmbientController();
    final steps = widget.steps;
    final isLast = _page >= steps.length - 1;
    final step = steps[_page];

    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.background,
            AppColors.surfaceTint,
            AppColors.backgroundWarm,
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Column(
        children: [
          Expanded(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                _OnboardingAmbientBackground(
                  animation: _ambient,
                  accent: step.accent,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                  child: AnimatedSwitcher(
                    duration: FinalExamConstants.pageTransition,
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: finalExamOnboardingTransition,
                    layoutBuilder: (currentChild, previousChildren) => Stack(
                      alignment: Alignment.topCenter,
                      clipBehavior: Clip.none,
                      children: [
                        ...previousChildren,
                        if (currentChild != null) currentChild,
                      ],
                    ),
                    child: _OnboardingStepCard(
                      key: ValueKey('onboarding-step-$_page'),
                      step: step,
                      stepIndex: _page,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(steps.length, (index) {
                final active = index == _page;
                final passed = index < _page;
                return _StepDot(
                  active: active,
                  passed: passed,
                  accent: step.accent,
                );
              }),
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.35),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            ),
            child: Text(
              key: ValueKey('step-label-$_page'),
              tr(
                'training.final_exam.flow.step_indicator',
                namedArgs: {
                  'current': '${_page + 1}',
                  'total': '${steps.length}',
                },
              ),
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 8),
          PrimaryCTABar(
            label: isLast
                ? tr('training.final_exam.flow.start_exam')
                : tr('training.final_exam.flow.next_button'),
            onPressed: _goNext,
            backgroundColor: AppColors.primaryDeep,
          ),
        ],
      ),
    );
  }
}

class _OnboardingAmbientBackground extends StatelessWidget {
  const _OnboardingAmbientBackground({
    required this.animation,
    required this.accent,
  });

  final Animation<double> animation;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final drift = animation.value;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              top: 28 + drift * 18,
              right: -18,
              child: _GlowOrb(
                size: 120,
                color: accent.withValues(alpha: 0.14 + drift * 0.06),
              ),
            ),
            Positioned(
              top: 140 - drift * 22,
              left: -28,
              child: _GlowOrb(
                size: 96,
                color: AppColors.primary.withValues(alpha: 0.08 + drift * 0.05),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
        ),
      ),
    );
  }
}

class _StepDot extends StatelessWidget {
  const _StepDot({
    required this.active,
    required this.passed,
    required this.accent,
  });

  final bool active;
  final bool passed;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final color = active || passed ? accent : AppColors.primary.withValues(alpha: 0.18);

    return AnimatedScale(
      scale: active ? 1.18 : 1,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutBack,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        width: active ? 24 : passed ? 10 : 8,
        height: 8,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(TrainingTokens.radiusPill),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.35),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
      ),
    );
  }
}

class _OnboardingStepCard extends StatefulWidget {
  const _OnboardingStepCard({
    super.key,
    required this.step,
    required this.stepIndex,
  });

  final FinalExamOnboardingStep step;
  final int stepIndex;

  @override
  State<_OnboardingStepCard> createState() => _OnboardingStepCardState();
}

class _OnboardingStepCardState extends State<_OnboardingStepCard>
    with SingleTickerProviderStateMixin {
  AnimationController? _cardController;
  Animation<double>? _cardElevation;
  Animation<double>? _cardTilt;

  Duration get _stagger => FinalExamConstants.onboardingStaggerStep;

  void _ensureCardAnimations({bool replay = false}) {
    if (_cardController == null) {
      _cardController = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 680),
      );
      _cardElevation = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _cardController!, curve: Curves.easeOutCubic),
      );
      _cardTilt = Tween<double>(begin: 0.03, end: 0).animate(
        CurvedAnimation(parent: _cardController!, curve: Curves.easeOutCubic),
      );
      unawaited(_cardController!.forward());
      return;
    }
    if (replay) {
      _cardController!
        ..reset()
        ..forward();
    }
  }

  @override
  void initState() {
    super.initState();
    _ensureCardAnimations();
  }

  @override
  void reassemble() {
    super.reassemble();
    _ensureCardAnimations();
  }

  @override
  void didUpdateWidget(covariant _OnboardingStepCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.stepIndex != widget.stepIndex) {
      _ensureCardAnimations(replay: true);
    }
  }

  @override
  void dispose() {
    _cardController?.dispose();
    _cardController = null;
    _cardElevation = null;
    _cardTilt = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _ensureCardAnimations();
    final step = widget.step;
    final cardController = _cardController!;
    final cardElevation = _cardElevation!;
    final cardTilt = _cardTilt!;

    return AnimatedBuilder(
      animation: cardController,
      builder: (context, child) {
        final lift = cardElevation.value;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.001)
            ..rotateZ(cardTilt.value * (widget.stepIndex.isEven ? 1 : -1)),
          child: Transform.translate(
            offset: Offset(0, (1 - lift) * 18),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(TrainingTokens.radiusCard),
                boxShadow: [
                  BoxShadow(
                    color: step.accent.withValues(alpha: 0.08 * lift),
                    blurRadius: 24 * lift,
                    offset: Offset(0, 14 * lift),
                  ),
                  BoxShadow(
                    color: AppColors.black.withValues(alpha: 0.06 * lift),
                    blurRadius: 18 * lift,
                    offset: Offset(0, 8 * lift),
                  ),
                ],
              ),
              child: child,
            ),
          ),
        );
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(22, 28, 22, 24),
        decoration: TrainingTokens.editorialCardDecoration(
          backgroundColor: AppColors.surface,
        ),
        child: Column(
          children: [
            FinalExamStaggerReveal(
              delay: Duration.zero,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
                decoration: BoxDecoration(
                  gradient: TrainingTokens.inkGradient(intensity: 0.95),
                  borderRadius: BorderRadius.circular(TrainingTokens.radiusCard),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    FinalExamStaggerReveal(
                      delay: _stagger,
                      child: Container(
                        width: 92,
                        height: 92,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: step.accent.withValues(alpha: 0.14),
                        ),
                      ),
                    ),
                    FinalExamStaggerReveal(
                      delay: _stagger * 2,
                      child: _AnimatedStepIcon(
                        icon: step.icon,
                        accent: step.accent,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            FinalExamStaggerReveal(
              delay: _stagger * 3,
              child: Text(
                tr(step.titleKey, namedArgs: step.namedArgs),
                textAlign: TextAlign.center,
                style: AppTextStyles.headlineSmall.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                ),
              ),
            ),
            const SizedBox(height: 14),
            FinalExamStaggerReveal(
              delay: _stagger * 4,
              offset: const Offset(0, 0.1),
              child: Text(
                tr(step.bodyKey, namedArgs: step.namedArgs),
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyLarge.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.45,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnimatedStepIcon extends StatefulWidget {
  const _AnimatedStepIcon({
    required this.icon,
    required this.accent,
  });

  final IconData icon;
  final Color accent;

  @override
  State<_AnimatedStepIcon> createState() => _AnimatedStepIconState();
}

class _AnimatedStepIconState extends State<_AnimatedStepIcon>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  Animation<double>? _scale;
  Animation<double>? _spin;

  void _ensureIconAnimations() {
    if (_controller != null) return;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 760),
    );
    _scale = Tween<double>(begin: 0.55, end: 1).animate(
      CurvedAnimation(parent: _controller!, curve: Curves.elasticOut),
    );
    _spin = Tween<double>(begin: -0.18, end: 0).animate(
      CurvedAnimation(parent: _controller!, curve: Curves.easeOutBack),
    );
    unawaited(_controller!.forward());
  }

  @override
  void initState() {
    super.initState();
    _ensureIconAnimations();
  }

  @override
  void reassemble() {
    super.reassemble();
    _ensureIconAnimations();
  }

  @override
  void dispose() {
    _controller?.dispose();
    _controller = null;
    _scale = null;
    _spin = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _ensureIconAnimations();
    final controller = _controller!;
    final scale = _scale!;
    final spin = _spin!;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) => Transform.rotate(
        angle: spin.value * math.pi,
        child: Transform.scale(
          scale: scale.value,
          child: child,
        ),
      ),
      child: Icon(
        widget.icon,
        size: 56,
        color: widget.accent,
      ),
    );
  }
}
