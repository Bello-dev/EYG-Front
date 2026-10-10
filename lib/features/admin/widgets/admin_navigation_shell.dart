import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/access_control.dart';
import '../../../core/di/current_user_provider.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';

/// Shared bottom navigation for every admin workspace page.
class AdminNavigationShell extends ConsumerWidget {
  const AdminNavigationShell({required this.child, super.key});

  final Widget child;

  static const _items = <_AdminNavigationItem>[
    _AdminNavigationItem(
      path: RoutePaths.adminDashboard,
      icon: Icons.dashboard_outlined,
      activeIcon: Icons.dashboard_rounded,
      labelKey: 'admin.nav_dashboard',
    ),
    _AdminNavigationItem(
      path: RoutePaths.adminUsers,
      icon: Icons.people_outline,
      activeIcon: Icons.people_rounded,
      labelKey: 'admin.nav_users',
    ),
    _AdminNavigationItem(
      path: RoutePaths.adminCourses,
      icon: Icons.menu_book_outlined,
      activeIcon: Icons.menu_book_rounded,
      labelKey: 'admin.nav_courses',
    ),
    _AdminNavigationItem(
      path: RoutePaths.adminCertificates,
      icon: Icons.workspace_premium_outlined,
      activeIcon: Icons.workspace_premium_rounded,
      labelKey: 'admin.nav_certificates',
    ),
    _AdminNavigationItem(
      path: RoutePaths.adminMentors,
      icon: Icons.school_outlined,
      activeIcon: Icons.school_rounded,
      labelKey: 'admin.nav_supervision',
    ),
  ];

  bool _isSelected(String location, String path) =>
      location == path || location.startsWith('$path/');

  void _onTap(BuildContext context, String path) {
    if (!_isSelected(GoRouterState.of(context).uri.path, path)) {
      context.go(path);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider).value;
    final items = _items.where((item) {
      if (user == null) return false;
      return AccessControl.canAccessPath(user, item.path);
    }).toList();
    return Scaffold(
      backgroundColor: AppColors.background,
      body: child,
      bottomNavigationBar: _navigationBar(context, items),
    );
  }

  Widget _navigationBar(
    BuildContext context,
    List<_AdminNavigationItem> items,
  ) {
    final location = GoRouterState.of(context).uri.path;
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < 410;

    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(8, 8, 8, compact ? 10 : 12),
        color: AppColors.primaryDeep,
        child: Row(
          children: [
            for (final item in items)
              Expanded(
                child: InkWell(
                  onTap: () => _onTap(context, item.path),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: width < 360 ? 2 : 5,
                      vertical: compact ? 5 : 7,
                    ),
                    child: _AdminNavigationBarItem(
                      item: item,
                      selected: _isSelected(location, item.path),
                      compact: compact,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

}

class _AdminNavigationBarItem extends StatelessWidget {
  const _AdminNavigationBarItem({
    required this.item,
    required this.selected,
    required this.compact,
  });

  final _AdminNavigationItem item;
  final bool selected;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.white.withValues(alpha: selected ? 1 : 0.64);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 3,
          width: selected ? 22 : 0,
          margin: const EdgeInsets.only(bottom: 7),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        Icon(
          selected ? item.activeIcon : item.icon,
          color: color,
          size: compact ? 21 : 23,
        ),
        const SizedBox(height: 4),
        Text(
          tr(item.labelKey),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: color,
            fontSize: compact ? 9 : 10,
            fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _AdminNavigationItem {
  const _AdminNavigationItem({
    required this.path,
    required this.icon,
    required this.activeIcon,
    required this.labelKey,
  });

  final String path;
  final IconData icon;
  final IconData activeIcon;
  final String labelKey;
}
