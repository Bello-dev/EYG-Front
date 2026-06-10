import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';

/// Legacy submit-report route — redirects mentors to the Mentees tab
/// where session reporting is handled.
class SubmitReportView extends StatefulWidget {
  const SubmitReportView({super.key});

  @override
  State<SubmitReportView> createState() => _SubmitReportViewState();
}

class _SubmitReportViewState extends State<SubmitReportView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.go('${RoutePaths.home}?tab=mentees');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('reporting.use_mentees_tab')),
          backgroundColor: AppColors.primary,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(color: AppColors.primary),
          const SizedBox(height: 16),
          Text(tr('reporting.redirecting_to_mentees')),
        ],
      ),
    ),
  );
}
