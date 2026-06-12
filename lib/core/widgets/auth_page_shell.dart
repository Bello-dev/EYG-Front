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
        EdgeInsets.all(
          context.responsiveValue(compact: 20, medium: 24, expanded: 28),
        ),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(30),
      border: Border.all(color: AppColors.primary.withValues(alpha: 0.08)),
      boxShadow: [
        BoxShadow(
          color: AppColors.primary.withValues(alpha: 0.07),
          blurRadius: 28,
          offset: const Offset(0, 14),
        ),
      ],
    ),
    child: child,
  );
}

/// Alias for non-auth screens using the same gradient shell.
typedef AppPageShell = AuthPageShell;
