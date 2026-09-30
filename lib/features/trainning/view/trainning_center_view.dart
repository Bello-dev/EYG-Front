import 'package:flutter/material.dart';

import 'courses_view.dart';

/// Consolidated training entry point.
///
/// The old demo-based screen has been replaced by the backend-driven
/// courses experience to keep a single training flow.
class TrainingCenterView extends StatelessWidget {
  const TrainingCenterView({super.key});

  @override
  Widget build(BuildContext context) => const CoursesView();
}
