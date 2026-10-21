import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:omundu/features/home/view/home_view.dart' show HomeView;

import '../../features/home/widgets/bottom_nav_bar.dart';
import '../di/current_user_provider.dart';
import '../platform/system_bars.dart';
import '../router/app_router.dart';
import '../theme/app_colors.dart';

/// Scaffold with the main bottom navigation bar for routes outside [HomeView].
class MainShellScaffold extends ConsumerWidget {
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
    context.go(index == 0 ? RoutePaths.home : '${RoutePaths.home}?tab=$index');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      AnnotatedRegion<SystemUiOverlayStyle>(
        value: systemBarsOnDarkNav,
        child: Scaffold(
          backgroundColor: backgroundColor,
          appBar: appBar,
          body: body,
          floatingActionButton: floatingActionButton,
          bottomNavigationBar: BottomNavBar(
            currentIndex: bottomNavIndex,
            items: homeNavItems(
              ref.watch(currentUserProvider).valueOrNull?.role,
            ),
            onTap: (index) => _onNavTap(context, index),
          ),
        ),
      );
}
