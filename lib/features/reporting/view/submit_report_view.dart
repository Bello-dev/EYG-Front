import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../home/widgets/maquette_role_drawers.dart';

/// Ouvre le tiroir rapport maquette puis retourne à l'accueil.
class SubmitReportView extends ConsumerStatefulWidget {
  const SubmitReportView({super.key});

  @override
  ConsumerState<SubmitReportView> createState() => _SubmitReportViewState();
}

class _SubmitReportViewState extends ConsumerState<SubmitReportView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await showMaquetteReportDrawer(context, ref);
      if (!mounted) return;
      context.go('${RoutePaths.home}?tab=reports');
    });
  }

  @override
  Widget build(BuildContext context) => const Scaffold(
    backgroundColor: AppColors.background,
    body: Center(child: CircularProgressIndicator(color: AppColors.primary)),
  );
}
