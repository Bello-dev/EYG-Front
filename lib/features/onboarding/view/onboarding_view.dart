import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:mentor_her/core/router/app_router.dart';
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
      backgroundColor: Colors.white, // Ensure light background
      body: SafeArea(
        child: SizedBox(
          width: double.infinity, // Ensure full width for centering
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Logo
              const SizedBox(height: 48),
              SvgPicture.asset(
                'assets/images/mentor_her_logo.svg',
                height: 200,
              ),

              const SizedBox(height: 24),
              // Description
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Text(
                  tr('onboarding.description'),
                  style: Theme.of(
                    context,
                  ).textTheme.bodyLarge?.copyWith(color: Colors.grey),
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
                    borderRadius: BorderRadius.circular(8),
                  ),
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
    );
  }
}
