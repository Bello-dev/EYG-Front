import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/platform/exam_screen_guard.dart';

/// Keeps screenshot protection active during the exam, including after resume.
class ExamScreenGuardScope extends StatefulWidget {
  const ExamScreenGuardScope({
    super.key,
    required this.enabled,
    required this.child,
  });

  final bool enabled;
  final Widget child;

  @override
  State<ExamScreenGuardScope> createState() => _ExamScreenGuardScopeState();
}

class _ExamScreenGuardScopeState extends State<ExamScreenGuardScope>
    with WidgetsBindingObserver {
  bool _guardApplied = false;

  Future<void> _applyGuard() async {
    if (_guardApplied) return;
    await enableExamScreenGuard();
    _guardApplied = true;
  }

  Future<void> _releaseGuard() async {
    if (!_guardApplied) return;
    await disableExamScreenGuard();
    _guardApplied = false;
  }

  Future<void> _forceReleaseGuard() async {
    await disableExamScreenGuard();
    _guardApplied = false;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.enabled) {
      unawaited(_applyGuard());
    }
  }

  @override
  void didUpdateWidget(covariant ExamScreenGuardScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled == widget.enabled) return;
    if (widget.enabled) {
      unawaited(_applyGuard());
    } else {
      unawaited(_releaseGuard());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    if (widget.enabled) {
      unawaited(_applyGuard());
    } else {
      unawaited(_forceReleaseGuard());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_guardApplied) {
      unawaited(_releaseGuard());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
