import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';

/// Back control for admin screens: pops when possible, otherwise [fallbackRoute].
class AdminBackButton extends StatelessWidget {
  const AdminBackButton({
    super.key,
    this.fallbackRoute = RoutePaths.adminDashboard,
  });

  final String fallbackRoute;

  void _onPressed(BuildContext context) {
    if (context.canPop()) {
      context.pop();
      return;
    }
    context.go(fallbackRoute);
  }

  @override
  Widget build(BuildContext context) => IconButton(
        icon: const Icon(Icons.arrow_back_rounded),
        onPressed: () => _onPressed(context),
      );
}
