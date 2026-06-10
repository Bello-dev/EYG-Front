import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:mentor_her/core/layout/responsive.dart';
import 'package:mentor_her/core/router/app_router.dart';
import 'package:mentor_her/core/theme/app_colors.dart';
import 'package:mentor_her/core/theme/app_text_styles.dart';
import 'package:mentor_her/core/widgets/auth_page_shell.dart';
import 'package:mentor_her/features/onboarding/providers/onboarding_provider.dart';

/// Onboarding View
///
/// Displays onboarding slides with navigation controls.
class OnboardingView extends ConsumerWidget {
  const OnboardingView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logoSize = context.screenWidth.clamp(160.0, 260.0) * 0.72;
    final bottomGap = context.isCompactHeight ? 24.0 : 48.0;

    return AuthPageShell(
      body: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: context.pageHorizontalPadding,
            vertical: 16,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: constraints.maxHeight - context.viewPadding.vertical,
            ),
            child: ResponsiveContent(
              alignment: Alignment.center,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(height: context.isCompactHeight ? 16 : 32),
                  Container(
                    width: logoSize,
                    height: logoSize,
                    padding: EdgeInsets.all(logoSize * 0.1),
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
                    child: SvgPicture.asset(
                      'assets/images/mentor_her_logo.svg',
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    tr('onboarding.description'),
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.45,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: bottomGap),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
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
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () async {
                      await ref.read(onboardingProvider.notifier).complete();
                      if (context.mounted) {
                        context.go(RoutePaths.login);
                      }
                    },
                    child: Text(tr('onboarding.login_link')),
                  ),
                  SizedBox(height: bottomGap),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
