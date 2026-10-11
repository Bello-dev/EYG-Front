import 'package:flutter/material.dart';

import 'courses_view.dart';

/// Point d’entrée formation : parcours cours unique, données LMS backend.
class TrainingCenterView extends StatelessWidget {
  const TrainingCenterView({super.key});

  @override
  Widget build(BuildContext context) => const CoursesView(embeddedInHomeShell: true);
}
