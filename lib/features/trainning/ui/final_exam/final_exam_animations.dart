import 'package:flutter/material.dart';

import 'final_exam_constants.dart';

class FinalExamFadeSlide extends StatelessWidget {
  const FinalExamFadeSlide({
    super.key,
    required this.child,
    this.offset = const Offset(0, 0.08),
    this.duration = const Duration(milliseconds: 380),
    this.curve = Curves.easeOutCubic,
  });

  final Widget child;
  final Offset offset;
  final Duration duration;
  final Curve curve;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: duration,
      curve: curve,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(
            offset.dx * (1 - value) * 40,
            offset.dy * (1 - value) * 40,
          ),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

class FinalExamScaleIn extends StatelessWidget {
  const FinalExamScaleIn({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 520),
  });

  final Widget child;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.82, end: 1),
      duration: duration,
      curve: Curves.elasticOut,
      builder: (context, value, child) => Transform.scale(
        scale: value,
        child: Opacity(
          opacity: ((value - 0.82) / 0.18).clamp(0, 1),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// Staggered fade + slide reveal for onboarding card content.
class FinalExamStaggerReveal extends StatefulWidget {
  const FinalExamStaggerReveal({
    super.key,
    required this.delay,
    required this.child,
    this.duration = FinalExamConstants.onboardingRevealDuration,
    this.offset = const Offset(0, 0.14),
    this.slideAxis = Axis.vertical,
  });

  final Duration delay;
  final Duration duration;
  final Offset offset;
  final Axis slideAxis;
  final Widget child;

  @override
  State<FinalExamStaggerReveal> createState() => _FinalExamStaggerRevealState();
}

class _FinalExamStaggerRevealState extends State<FinalExamStaggerReveal>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  Animation<double>? _opacity;
  Animation<Offset>? _slide;
  Animation<double>? _scale;

  void _ensureAnimations() {
    if (_controller != null) return;
    _controller = AnimationController(vsync: this, duration: widget.duration);
    final curve = CurvedAnimation(
      parent: _controller!,
      curve: Curves.easeOutCubic,
    );
    _opacity = Tween<double>(begin: 0, end: 1).animate(curve);
    _slide = Tween<Offset>(
      begin: widget.slideAxis == Axis.vertical
          ? Offset(0, widget.offset.dy)
          : Offset(widget.offset.dx, 0),
      end: Offset.zero,
    ).animate(curve);
    _scale = Tween<double>(begin: 0.94, end: 1).animate(
      CurvedAnimation(parent: _controller!, curve: Curves.easeOutBack),
    );
    Future<void>.delayed(widget.delay, () {
      if (mounted) _controller?.forward();
    });
  }

  @override
  void initState() {
    super.initState();
    _ensureAnimations();
  }

  @override
  void reassemble() {
    super.reassemble();
    _ensureAnimations();
  }

  @override
  void dispose() {
    _controller?.dispose();
    _controller = null;
    _opacity = null;
    _slide = null;
    _scale = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _ensureAnimations();
    return FadeTransition(
      opacity: _opacity!,
      child: SlideTransition(
        position: _slide!,
        child: ScaleTransition(
          scale: _scale!,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Forward page transition for onboarding steps.
Widget finalExamOnboardingTransition(Widget child, Animation<double> animation) {
  final curved = CurvedAnimation(
    parent: animation,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );
  final slide = Tween<Offset>(
    begin: const Offset(0.16, 0.05),
    end: Offset.zero,
  ).animate(curved);
  final scale = Tween<double>(begin: 0.9, end: 1).animate(curved);
  final rotation = Tween<double>(begin: 0.02, end: 0).animate(curved);

  return FadeTransition(
    opacity: curved,
    child: SlideTransition(
      position: slide,
      child: ScaleTransition(
        scale: scale,
        child: AnimatedBuilder(
          animation: rotation,
          builder: (context, child) => Transform.rotate(
            angle: rotation.value,
            child: child,
          ),
          child: child,
        ),
      ),
    ),
  );
}

Widget finalExamSwitcher({
  required Widget child,
  required Object switchKey,
  Duration duration = const Duration(milliseconds: 380),
  bool questionMode = false,
}) {
  return AnimatedSwitcher(
    duration: duration,
    switchInCurve: Curves.easeOutCubic,
    switchOutCurve: Curves.easeInCubic,
    transitionBuilder: questionMode
        ? finalExamQuestionTransition
        : (child, animation) {
            final slide = Tween<Offset>(
              begin: const Offset(0.06, 0),
              end: Offset.zero,
            ).animate(
              CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
            );
            return FadeTransition(
              opacity: animation,
              child: SlideTransition(position: slide, child: child),
            );
          },
    layoutBuilder: (currentChild, previousChildren) => Stack(
      alignment: Alignment.topCenter,
      clipBehavior: Clip.none,
      children: [
        ...previousChildren,
        if (currentChild != null) currentChild,
      ],
    ),
    child: KeyedSubtree(key: ValueKey(switchKey), child: child),
  );
}

/// Vertical slide + scale for question changes.
Widget finalExamQuestionTransition(Widget child, Animation<double> animation) {
  final curved = CurvedAnimation(
    parent: animation,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );
  final slide = Tween<Offset>(
    begin: const Offset(0, 0.12),
    end: Offset.zero,
  ).animate(curved);
  final scale = Tween<double>(begin: 0.94, end: 1).animate(curved);

  return FadeTransition(
    opacity: curved,
    child: SlideTransition(
      position: slide,
      child: ScaleTransition(scale: scale, child: child),
    ),
  );
}
