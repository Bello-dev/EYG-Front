import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:mentor_her/core/theme/app_colors.dart';

/// Bottom Navigation Bar Widget
///
/// Displays the main app navigation with 4 tabs
class BottomNavBar extends StatelessWidget {
  const BottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });
  final int currentIndex;
  final Function(int) onTap;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
      color: AppColors.primaryDeep,
      child: Row(
        children: [
          _buildNavItem(
            context,
            icon: Icons.home_outlined,
            activeIcon: Icons.home_rounded,
            label: tr('nav.home'),
            index: 0,
          ),
          _buildNavItem(
            context,
            icon: Icons.school_outlined,
            activeIcon: Icons.school_rounded,
            label: tr('nav.training'),
            index: 1,
          ),
          _buildNavItem(
            context,
            icon: Icons.people_outline,
            activeIcon: Icons.people_rounded,
            label: tr('nav.mentees'),
            index: 2,
          ),
          _buildNavItem(
            context,
            icon: Icons.settings_outlined,
            activeIcon: Icons.settings_rounded,
            label: tr('nav.settings'),
            index: 3,
          ),
        ],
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
    final color = AppColors.white.withValues(alpha: isActive ? 1 : 0.64);
    final width = MediaQuery.sizeOf(context).width;
    final veryCompact = width < 360;
    final compact = width < 410;

    return Expanded(
      child: InkWell(
        onTap: () => onTap(index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          padding: EdgeInsets.symmetric(
            horizontal: veryCompact ? 2 : 6,
            vertical: compact ? 6 : 8,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                height: 3,
                width: isActive ? 22 : 0,
                margin: const EdgeInsets.only(bottom: 7),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Icon(
                isActive ? activeIcon : icon,
                color: color,
                size: veryCompact ? 21 : 23,
              ),
              if (!veryCompact) ...[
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
            ],
          ),
        ),
      ),
    );
  }
}
