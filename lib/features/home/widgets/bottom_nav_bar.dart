import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/material_symbols_icons.dart';

import '../../auth/model/user_model.dart';

/// Bottom Navigation Bar Widget
///
/// Barre principale : 3 onglets métier + Paramètres (comme la maquette).
class HomeNavItem {
  const HomeNavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
}

List<HomeNavItem> homeNavItems(UserRole? role, {int? teamCount}) {
  final teamLabel = teamCount != null
      ? tr('nav.team_count', namedArgs: {'count': '$teamCount'})
      : tr('nav.team');
  final roleTabs = switch (role) {
    UserRole.adminHq || UserRole.superAdmin => [
      HomeNavItem(
        label: tr('nav.home_hq'),
        icon: Symbols.hub,
        activeIcon: Symbols.hub,
      ),
      HomeNavItem(
        label: tr('nav.analytics'),
        icon: Symbols.analytics,
        activeIcon: Symbols.analytics,
      ),
      HomeNavItem(
        label: tr('nav.network'),
        icon: Symbols.lan,
        activeIcon: Symbols.lan,
      ),
    ],
    UserRole.sectorChief || UserRole.regionalDirector => [
      HomeNavItem(
        label: tr('nav.home'),
        icon: Symbols.dashboard,
        activeIcon: Symbols.dashboard,
      ),
      HomeNavItem(
        label: teamLabel,
        icon: Symbols.supervisor_account,
        activeIcon: Symbols.supervisor_account,
      ),
      HomeNavItem(
        label: tr('nav.risks'),
        icon: Symbols.warning,
        activeIcon: Symbols.warning,
      ),
    ],
    UserRole.mentor => [
      HomeNavItem(
        label: tr('nav.home'),
        icon: Symbols.home,
        activeIcon: Symbols.home,
      ),
      HomeNavItem(
        label: tr('nav.reports'),
        icon: Symbols.assignment,
        activeIcon: Symbols.assignment,
      ),
      HomeNavItem(
        label: tr('nav.beneficiaries'),
        icon: Symbols.groups,
        activeIcon: Symbols.groups,
      ),
    ],
    _ => [
      HomeNavItem(
        label: tr('nav.home'),
        icon: Symbols.home,
        activeIcon: Symbols.home,
      ),
      HomeNavItem(
        label: tr('nav.training'),
        icon: Symbols.school,
        activeIcon: Symbols.school,
      ),
      HomeNavItem(
        label: tr('nav.become_mentor'),
        icon: Symbols.arrow_circle_up,
        activeIcon: Symbols.arrow_circle_up,
      ),
    ],
  };
  return [
    ...roleTabs,
    HomeNavItem(
      label: tr('nav.settings'),
      icon: Symbols.settings,
      activeIcon: Symbols.settings,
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
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    decoration: const BoxDecoration(
      color: Color(0xFF073D77),
      border: Border(top: BorderSide(color: Color(0xFF0E4E96), width: 2)),
      boxShadow: [BoxShadow(color: Color(0xFF04254A), offset: Offset(0, -4))],
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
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
    final compact = width < 600;
    final expanded = width >= 900;

    final navChild = AnimatedContainer(
      duration: const Duration(milliseconds: 80),
      padding: EdgeInsets.symmetric(
        horizontal: width < 360 ? 2 : 6,
        vertical: compact
            ? 5
            : expanded
            ? 12
            : 8,
      ),
      decoration: isActive
          ? BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.22),
                width: 1.5,
              ),
              boxShadow: const [
                BoxShadow(color: Color(0xFF04254A), offset: Offset(0, 2.5)),
              ],
            )
          : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isActive ? activeIcon : icon,
            color: color,
            size: width < 360
                ? 20
                : expanded
                ? 28
                : 24,
            fill: isActive ? 1.0 : 0.0,
            weight: isActive ? 700 : 500,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: color,
              fontSize: compact
                  ? 10
                  : expanded
                  ? 14
                  : 12,
              fontWeight: isActive ? FontWeight.w900 : FontWeight.w700,
            ),
          ),
        ],
      ),
    );

    return Expanded(
      child: InkWell(onTap: () => onTap(index), child: navChild),
    );
  }
}
