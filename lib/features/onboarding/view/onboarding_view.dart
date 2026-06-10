import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:mentor_her/core/router/app_router.dart';
import 'package:mentor_her/core/theme/app_colors.dart';
import 'package:mentor_her/core/theme/app_text_styles.dart';
import 'package:mentor_her/features/onboarding/providers/onboarding_provider.dart';

/// Onboarding View
///
/// Displays onboarding slides with navigation controls.
class OnboardingView extends ConsumerWidget {
  const OnboardingView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // ViewModel not needed if we are just navigating for now

    return Scaffold(
      backgroundColor: AppColors.background,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppColors.background,
              AppColors.surfaceTint,
              AppColors.backgroundWarm,
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: SizedBox(
            width: double.infinity,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Logo
                const SizedBox(height: 48),
                Container(
                  width: 220,
                  height: 220,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(46),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.08),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.08),
                        blurRadius: 34,
                        offset: const Offset(0, 18),
                      ),
                    ],
                  ),
                  child: SvgPicture.asset('assets/images/mentor_her_logo.svg'),
                ),

                const SizedBox(height: 24),
                // Description
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  child: Text(
                    tr('onboarding.description'),
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.45,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),

                const Spacer(),

                // Get Started Button
                ElevatedButton(
                  onPressed: () async {
                    await ref.read(onboardingProvider.notifier).complete();
                    if (context.mounted) {
                      context.go(RoutePaths.register);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  child: Text(
                    tr('onboarding.get_started'),
                    style: AppTextStyles.button,
                  ),
                ),

                const SizedBox(height: 16),

                // Login Link
                TextButton(
                  onPressed: () async {
                    await ref.read(onboardingProvider.notifier).complete();
                    if (context.mounted) {
                      context.go(RoutePaths.login);
                    }
                  },
                  child: Text(tr('onboarding.login_link')),
                ),

                const SizedBox(height: 96),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
