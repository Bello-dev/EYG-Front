import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../auth/model/user_model.dart';

/// Bottom Navigation Bar Widget
///
/// Barre principale : 3 onglets métier + Paramètres (comme la maquette).
class HomeNavItem {
  const HomeNavItem({required this.label, required this.icon, required this.activeIcon});

  final String label;
  final IconData icon;
  final IconData activeIcon;
}

List<HomeNavItem> homeNavItems(UserRole? role) {
  final roleTabs = switch (role) {
    UserRole.adminHq || UserRole.superAdmin => [
      HomeNavItem(label: tr('nav.home_hq'), icon: Icons.hub_outlined, activeIcon: Icons.hub),
      HomeNavItem(label: tr('nav.analytics'), icon: Icons.analytics_outlined, activeIcon: Icons.analytics),
      HomeNavItem(label: tr('nav.network'), icon: Icons.lan_outlined, activeIcon: Icons.lan),
    ],
    UserRole.sectorChief || UserRole.regionalDirector => [
      HomeNavItem(label: tr('nav.home'), icon: Icons.dashboard_outlined, activeIcon: Icons.dashboard),
      HomeNavItem(label: tr('nav.team'), icon: Icons.supervisor_account_outlined, activeIcon: Icons.supervisor_account),
      HomeNavItem(label: tr('nav.risks'), icon: Icons.warning_amber_outlined, activeIcon: Icons.warning_amber),
    ],
    UserRole.mentor => [
      HomeNavItem(label: tr('nav.home'), icon: Icons.home_outlined, activeIcon: Icons.home),
      HomeNavItem(label: tr('nav.reports'), icon: Icons.assignment_outlined, activeIcon: Icons.assignment),
      HomeNavItem(label: tr('nav.beneficiaries'), icon: Icons.groups_outlined, activeIcon: Icons.groups),
    ],
    _ => [
      HomeNavItem(label: tr('nav.home'), icon: Icons.home_outlined, activeIcon: Icons.home),
      HomeNavItem(label: tr('nav.training'), icon: Icons.school_outlined, activeIcon: Icons.school),
      HomeNavItem(label: tr('nav.become_mentor'), icon: Icons.volunteer_activism_outlined, activeIcon: Icons.volunteer_activism),
    ],
  };
  return [
    ...roleTabs,
    HomeNavItem(
      label: tr('nav.settings'),
      icon: Icons.lock_outline,
      activeIcon: Icons.lock,
    ),
  ];
}

class BottomNavBar extends StatelessWidget {
  const BottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });
  final int currentIndex;
  final Function(int) onTap;
  final List<HomeNavItem> items;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return ColoredBox(
    color: const Color(0xFF073D77),
    child: Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFF0E4E96), width: 2)),
        boxShadow: [BoxShadow(color: Color(0xFF04254A), offset: Offset(0, -4))],
      ),
      child: Row(
        children: [
          for (var index = 0; index < items.length; index++)
            _buildNavItem(
              context,
              icon: items[index].icon,
              activeIcon: items[index].activeIcon,
              label: items[index].label,
              index: index,
            ),
        ],
      ),
      ),
      ),
    );
  }

  Widget _buildNavItem(
    BuildContext context, {
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required int index,
  }) {
    final isActive = currentIndex == index;
    final color = Colors.white.withValues(alpha: isActive ? 1 : 0.64);
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < 430 || items.length > 3;

    return Expanded(
      child: InkWell(
        onTap: () => onTap(index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 80),
          padding: EdgeInsets.symmetric(
            horizontal: width < 360 ? 2 : 6,
            vertical: compact ? 5 : 6,
          ),
          decoration: isActive
              ? BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.22), width: 1.5),
                  boxShadow: const [BoxShadow(color: Color(0xFF04254A), offset: Offset(0, 2.5))],
                )
              : null,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isActive ? activeIcon : icon,
                color: color,
                size: width < 360 ? 21 : 23,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: color,
                  fontSize: compact ? 10 : 11,
                  fontWeight: isActive ? FontWeight.w900 : FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
