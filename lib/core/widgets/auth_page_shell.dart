import 'package:flutter/material.dart';

import '../layout/responsive.dart';
import '../theme/app_colors.dart';

/// Shared gradient shell for auth and onboarding screens.
class AuthPageShell extends StatelessWidget {
  const AuthPageShell({
    super.key,
    required this.body,
    this.appBar,
    this.resizeToAvoidBottomInset = true,
  });

  final Widget body;
  final PreferredSizeWidget? appBar;
  final bool resizeToAvoidBottomInset;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    resizeToAvoidBottomInset: resizeToAvoidBottomInset,
    appBar: appBar,
    body: SizedBox.expand(
      child: DecoratedBox(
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
        child: SafeArea(child: body),
      ),
    ),
  );
}

/// Card container used on auth forms.
class AuthFormCard extends StatelessWidget {
  const AuthFormCard({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding:
        padding ??
        EdgeInsets.symmetric(
          horizontal: context.pageHorizontalPadding,
          vertical: context.responsiveValue(
            compact: 20,
            medium: 24,
            expanded: 28,
          ),
        ),
    decoration: BoxDecoration(
      color: AppColors.surface,
      border: Border.symmetric(
        horizontal: BorderSide(
          color: AppColors.primary.withValues(alpha: 0.08),
        ),
      ),
    ),
    child: child,
  );
}

/// Alias for non-auth screens using the same gradient shell.
typedef AppPageShell = AuthPageShell;
