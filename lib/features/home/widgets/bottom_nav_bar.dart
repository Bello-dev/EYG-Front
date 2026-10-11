import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/material_symbols_icons.dart';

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

List<HomeNavItem> homeNavItems(UserRole? role, {int? teamCount}) {
  final teamLabel = teamCount != null ? 'Équipe ($teamCount)' : tr('nav.team');
  final roleTabs = switch (role) {
    UserRole.adminHq || UserRole.superAdmin => [
      HomeNavItem(label: tr('nav.home_hq'), icon: Symbols.hub, activeIcon: Symbols.hub),
      HomeNavItem(label: tr('nav.analytics'), icon: Symbols.analytics, activeIcon: Symbols.analytics),
      HomeNavItem(label: tr('nav.network'), icon: Symbols.lan, activeIcon: Symbols.lan),
    ],
    UserRole.sectorChief || UserRole.regionalDirector => [
      HomeNavItem(label: tr('nav.home'), icon: Symbols.dashboard, activeIcon: Symbols.dashboard),
      HomeNavItem(label: teamLabel, icon: Symbols.supervisor_account, activeIcon: Symbols.supervisor_account),
      HomeNavItem(label: tr('nav.risks'), icon: Symbols.warning, activeIcon: Symbols.warning),
    ],
    UserRole.mentor => [
      HomeNavItem(label: tr('nav.home'), icon: Symbols.home, activeIcon: Symbols.home),
      HomeNavItem(label: tr('nav.reports'), icon: Symbols.assignment, activeIcon: Symbols.assignment),
      HomeNavItem(label: tr('nav.beneficiaries'), icon: Symbols.groups, activeIcon: Symbols.groups),
    ],
    _ => [
      HomeNavItem(label: tr('nav.home'), icon: Symbols.home, activeIcon: Symbols.home),
      HomeNavItem(label: tr('nav.training'), icon: Symbols.school, activeIcon: Symbols.school),
      HomeNavItem(label: tr('nav.become_mentor'), icon: Symbols.arrow_circle_up, activeIcon: Symbols.arrow_circle_up),
    ],
  };
  return [
    ...roleTabs,
    HomeNavItem(
      label: tr('nav.settings'),
      icon: Symbols.lock,
      activeIcon: Symbols.lock,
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
    return Container(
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
    );
  }

  Widget _buildNavItem(
    BuildContext context, {
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required int index,
  }) {
    final isLockedSettings = index == items.length - 1;
    final isActive = !isLockedSettings && currentIndex == index;
    final color = Colors.white.withValues(alpha: isLockedSettings ? 0.35 : (isActive ? 1 : 0.64));
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < 430 || items.length > 3;

    final navChild = AnimatedContainer(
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
            size: width < 360 ? 20 : 22,
            fill: isActive ? 1.0 : 0.0,
            weight: isActive ? 700 : 500,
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
    );

    return Expanded(
      child: InkWell(
        onTap: () => onTap(index),
        child: isLockedSettings
            ? ColorFiltered(
                colorFilter: const ColorFilter.matrix(<double>[
                  0.2126, 0.7152, 0.0722, 0, 0,
                  0.2126, 0.7152, 0.0722, 0, 0,
                  0.2126, 0.7152, 0.0722, 0, 0,
                  0, 0, 0, 1, 0,
                ]),
                child: navChild,
              )
            : navChild,
      ),
    );
  }
}
