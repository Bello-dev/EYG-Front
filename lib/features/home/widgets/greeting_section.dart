import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:omundu/core/di/current_user_provider.dart';
import 'package:omundu/core/layout/responsive.dart';
import 'package:omundu/core/platform/ios_webkit.dart';
import 'package:omundu/core/theme/app_colors.dart';

/// Greeting Section Widget
///
/// Displays a personalized, time-based greeting with the current user's name
class GreetingSection extends ConsumerWidget {
  const GreetingSection({super.key});

  /// Get time-based greeting
  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return tr('home.greeting_morning');
    } else if (hour < 17) {
      return tr('home.greeting_afternoon');
    } else {
      return tr('home.greeting_evening');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsyncValue = ref.watch(currentUserProvider);

    return userAsyncValue.when(
      data: (user) {
        final displayName = user?.displayName ?? tr('home.guest');
        return _GreetingHero(
          title: '${_getGreeting()}, $displayName',
          subtitle: tr('home.greeting_subtitle'),
        );
      },
      loading: () => Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          horizontal: context.pageHorizontalPadding,
          vertical: 24,
        ),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border(
            bottom: BorderSide(
              color: AppColors.primary.withValues(alpha: 0.08),
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LayoutBuilder(
              builder: (context, constraints) => Container(
                height: 28,
                width: constraints.maxWidth.clamp(160.0, 220.0),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) => Container(
                height: 16,
                width: constraints.maxWidth.clamp(180.0, 280.0),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          ],
        ),
      ),
      error: (error, stackTrace) => _GreetingHero(
        title: '${_getGreeting()}, ${tr('home.guest')}',
        subtitle: tr('home.greeting_subtitle'),
      ),
    );
  }
}

class _GreetingHero extends StatelessWidget {
  const _GreetingHero({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final primaryBubble = context.screenWidth < 380 ? 88.0 : 128.0;
    final secondaryBubble = context.screenWidth < 380 ? 74.0 : 108.0;
    final lite = isIosWebKitBrowser;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: context.pageHorizontalPadding,
        vertical: context.screenWidth < 380 ? 22 : 26,
      ),
      decoration: BoxDecoration(
        color: lite ? AppColors.primaryDeep : null,
        gradient: lite
            ? null
            : const LinearGradient(
                colors: [
                  AppColors.primaryDeep,
                  AppColors.primaryDark,
                  AppColors.primary,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
      ),
      child: Stack(
        children: [
          if (!lite)
          Positioned(
            right: -28,
            top: -36,
            child: Container(
              height: primaryBubble,
              width: primaryBubble,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.white.withValues(alpha: 0.08),
              ),
            ),
          ),
          if (!lite)
          Positioned(
            right: context.screenWidth < 380 ? 18 : 36,
            bottom: -48,
            child: Container(
              height: secondaryBubble,
              width: secondaryBubble,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.equality.withValues(alpha: 0.18),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: AppColors.white.withValues(alpha: 0.16),
                  ),
                ),
                child: Text(
                  tr('home.dashboard_badge'),
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                title,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: AppColors.white,
                  fontWeight: FontWeight.w900,
                  height: 1.12,
                  fontSize: context.screenWidth < 380 ? 22 : null,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.white.withValues(alpha: 0.84),
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _HeroPill(
                    icon: Icons.verified_user_outlined,
                    label: tr('home.secure_learning'),
                  ),
                  _HeroPill(
                    icon: Icons.auto_graph_rounded,
                    label: tr('home.track_progress'),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  const _HeroPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
    decoration: BoxDecoration(
      color: AppColors.white.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: AppColors.white, size: 15),
        const SizedBox(width: 7),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.white,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}
