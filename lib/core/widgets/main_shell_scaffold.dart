import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mentor_her/features/home/view/home_view.dart' show HomeView;

import '../../features/home/widgets/bottom_nav_bar.dart';
import '../router/app_router.dart';
import '../theme/app_colors.dart';

/// Scaffold with the main bottom navigation bar for routes outside [HomeView].
class MainShellScaffold extends StatelessWidget {
  const MainShellScaffold({
    super.key,
    required this.body,
    this.appBar,
    this.floatingActionButton,
    this.bottomNavIndex = -1,
    this.backgroundColor = AppColors.background,
  });

  final Widget body;
  final PreferredSizeWidget? appBar;
  final Widget? floatingActionButton;

  /// Active tab index (0–3). Use -1 when no tab should appear selected.
  final int bottomNavIndex;
  final Color backgroundColor;

  void _onNavTap(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go(RoutePaths.home);
      case 1:
        context.go('${RoutePaths.home}?tab=training');
      case 2:
        context.go('${RoutePaths.home}?tab=mentees');
      case 3:
        context.go('${RoutePaths.home}?tab=settings');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: backgroundColor,
    appBar: appBar,
    body: body,
    floatingActionButton: floatingActionButton,
    bottomNavigationBar: BottomNavBar(
      currentIndex: bottomNavIndex,
      onTap: (index) => _onNavTap(context, index),
    ),
  );
}
