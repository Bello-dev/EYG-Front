import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../core/layout/responsive.dart';
import '../../../core/neo/neo_page.dart';
import '../../../core/neo/neo_tokens.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/auth_page_shell.dart';

class ResponsiveAuthScaffold extends StatelessWidget {
  const ResponsiveAuthScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.form,
    required this.primaryAction,
    required this.footerText,
    required this.footerActionText,
    required this.footerRoute,
    this.privacyLabel,
    this.termsLabel,
    this.info,
    this.errorMessage,
    this.showProgressDots = false,
    this.centerTitle = false,
  });

  final String title;
  final String subtitle;
  final Widget form;
  final Widget primaryAction;
  final String footerText;
  final String footerActionText;
  final String footerRoute;
  final String? privacyLabel;
  final String? termsLabel;
  final String? info;
  final String? errorMessage;
  final bool showProgressDots;
  final bool centerTitle;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final keyboardOpen = context.viewInsets.bottom > 0;
    final horizontalPadding = size.width < 380
        ? 18.0
        : context.responsiveValue(compact: 22.0, medium: 40.0, expanded: 64.0);
    final verticalPadding = keyboardOpen ? 10.0 : 28.0;

    return AuthPageShell(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leadingWidth: 64,
        leading: Padding(
          padding: const EdgeInsetsDirectional.only(start: 14),
          child: Center(
            child: NeoIconButton(
              icon: Icons.arrow_back,
              tooltip: context.tr('common.back'),
              onTap: () => context.go(RoutePaths.onboarding),
            ),
          ),
        ),
        actions: [
          if (showProgressDots)
            const Padding(
              padding: EdgeInsetsDirectional.only(end: 18),
              child: _ProgressDots(activeIndex: 0),
            ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final twoPane = constraints.maxWidth >= 760 && !keyboardOpen;
          final content = twoPane
              ? Row(
                  children: [
                    Expanded(
                      flex: 5,
                      child: _BrandPanel(
                        title: title,
                        subtitle: subtitle,
                        compact: false,
                        centerText: false,
                      ),
                    ),
                    const SizedBox(width: 36),
                    Expanded(
                      flex: 5,
                      child: Align(
                        child: _AuthPanel(
                          form: form,
                          primaryAction: primaryAction,
                          footerText: footerText,
                          footerActionText: footerActionText,
                          footerRoute: footerRoute,
                          privacyLabel: privacyLabel,
                          termsLabel: termsLabel,
                          info: info,
                          errorMessage: errorMessage,
                        ),
                      ),
                    ),
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!keyboardOpen) ...[
                      _BrandPanel(
                        title: title,
                        subtitle: subtitle,
                        compact: true,
                        centerText: true,
                      ),
                      SizedBox(height: size.height < 680 ? 32 : 44),
                    ] else ...[
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: centerTitle ? TextAlign.center : null,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    _AuthPanel(
                      form: form,
                      primaryAction: primaryAction,
                      footerText: footerText,
                      footerActionText: footerActionText,
                      footerRoute: footerRoute,
                      privacyLabel: privacyLabel,
                      termsLabel: termsLabel,
                      info: info,
                      errorMessage: errorMessage,
                    ),
                  ],
                );

          // Padding lives inside the min-height box so Center actually
          // receives a bounded height from the viewport (ScrollView
          // otherwise passes infinite max height and content sticks to top).
          return SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  verticalPadding,
                  horizontalPadding,
                  verticalPadding + context.viewInsets.bottom,
                ),
                child: twoPane
                    ? IntrinsicHeight(child: content)
                    : Align(
                        alignment: keyboardOpen
                            ? Alignment.topCenter
                            : const Alignment(0, 0.12),
                        child: content,
                      ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel({
    required this.title,
    required this.subtitle,
    required this.compact,
    required this.centerText,
  });

  final String title;
  final String subtitle;
  final bool compact;
  final bool centerText;

  @override
  Widget build(BuildContext context) {
    final shortScreen = MediaQuery.sizeOf(context).height < 680;
    final veryNarrow = MediaQuery.sizeOf(context).width < 340;
    const markSize = 88.0;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: centerText
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        if (compact)
          Align(
            alignment: centerText ? Alignment.center : Alignment.centerLeft,
            child: SizedBox(
              height: shortScreen ? 36 : 44,
              width: 188,
              child: SvgPicture.asset(
                'assets/images/omundu_logo_horizontal.svg',
              ),
            ),
          )
        else
          Container(
            width: markSize,
            height: markSize,
            padding: const EdgeInsets.all(markSize * 0.14),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: const BorderRadius.all(Radius.circular(28)),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.14),
              ),
            ),
            child: SvgPicture.asset('assets/images/omundu_logo_mark.svg'),
          ),
        SizedBox(height: compact ? 36 : 40),
        Text(
          title,
          textAlign: centerText ? TextAlign.center : TextAlign.start,
          maxLines: veryNarrow ? 2 : 3,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w900,
            color: AppColors.textPrimary,
            fontSize: veryNarrow
                ? 24
                : compact
                ? 26
                : 40,
            height: 1.05,
          ),
        ),
        if (subtitle.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            subtitle,
            textAlign: centerText ? TextAlign.center : TextAlign.start,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: AppColors.textSecondary,
              height: 1.35,
            ),
          ),
        ],
      ],
    );
  }
}

class _AuthPanel extends StatelessWidget {
  const _AuthPanel({
    required this.form,
    required this.primaryAction,
    required this.footerText,
    required this.footerActionText,
    required this.footerRoute,
    this.privacyLabel,
    this.termsLabel,
    this.info,
    this.errorMessage,
  });

  final Widget form;
  final Widget primaryAction;
  final String footerText;
  final String footerActionText;
  final String footerRoute;
  final String? privacyLabel;
  final String? termsLabel;
  final String? info;
  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 600;
    final panelPadding = MediaQuery.sizeOf(context).width < 380 ? 18.0 : 24.0;
    final veryNarrow = MediaQuery.sizeOf(context).width < 340;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: NeoColors.edge, width: 2),
          boxShadow: const [
            BoxShadow(color: NeoColors.ledge, offset: Offset(0, 4)),
          ],
        ),
        child: Padding(
          padding: EdgeInsets.all(compact ? 16 : panelPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              form,
              if (errorMessage != null) ...[
                const SizedBox(height: 16),
                _MessageBox(
                  icon: Icons.error_outline_rounded,
                  text: errorMessage!,
                  color: AppColors.error,
                ),
              ],
              if (info != null) ...[
                const SizedBox(height: 16),
                _MessageBox(
                  icon: Icons.info_outline_rounded,
                  text: info!,
                  color: AppColors.primary,
                ),
              ],
              const SizedBox(height: 22),
              primaryAction,
              const SizedBox(height: 18),
              if (veryNarrow)
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      footerText,
                      style: const TextStyle(color: AppColors.textSecondary),
                      textAlign: TextAlign.center,
                    ),
                    TextButton(
                      onPressed: () => context.go(footerRoute),
                      child: Text(
                        footerActionText,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                )
              else
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 4,
                  children: [
                    Text(
                      footerText,
                      style: const TextStyle(color: AppColors.textSecondary),
                      textAlign: TextAlign.center,
                    ),
                    TextButton(
                      onPressed: () => context.go(footerRoute),
                      child: Text(
                        footerActionText,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
              if (privacyLabel != null) ...[
                const SizedBox(height: 4),
                Wrap(
                  alignment: WrapAlignment.center,
                  children: [
                    TextButton(
                      onPressed: () => context.push(RoutePaths.privacyPolicy),
                      child: Text(privacyLabel!),
                    ),
                    if (termsLabel != null)
                      TextButton(
                        onPressed: () => context.push(RoutePaths.termsOfUse),
                        child: Text(termsLabel!),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MessageBox extends StatelessWidget {
  const _MessageBox({
    required this.icon,
    required this.text,
    required this.color,
  });

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: color.withValues(alpha: 0.30), width: 2),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(color: color.withValues(alpha: 0.95), height: 1.3),
          ),
        ),
      ],
    ),
  );
}

class _ProgressDots extends StatelessWidget {
  const _ProgressDots({required this.activeIndex});

  final int activeIndex;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: List.generate(3, (index) {
      final active = index == activeIndex;
      return AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.symmetric(horizontal: 3),
        width: active ? 24 : 7,
        height: 7,
        decoration: BoxDecoration(
          color: active
              ? AppColors.primary
              : AppColors.primary.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(999),
        ),
      );
    }),
  );
}
