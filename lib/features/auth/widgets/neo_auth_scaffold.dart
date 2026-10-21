import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../core/neo/neo.dart';
import '../../../core/router/app_router.dart';

/// Écran d’authentification 3D : logo, carte formulaire, pied de page.
class NeoAuthScaffold extends StatelessWidget {
  const NeoAuthScaffold({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
    this.step,
    this.onBack,
    this.footerText,
    this.footerActionText,
    this.onFooterAction,
    this.showLegal = false,
    this.progress,
    this.belowCard = const [],
  });

  final String title;
  final String? subtitle;
  final String? step;
  final List<Widget> children;
  final VoidCallback? onBack;
  final String? footerText;
  final String? footerActionText;
  final VoidCallback? onFooterAction;
  final bool showLegal;

  /// Étape courante / total, ex. (1, 3).
  final (int, int)? progress;
  final List<Widget> belowCard;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final h = width < 380 ? 16.0 : 20.0;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: NeoColors.bg,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: MaquetteLayout.shellMaxWidth,
              ),
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(
                  h,
                  12,
                  h,
                  24 + MediaQuery.viewInsetsOf(context).bottom,
                ),
                children: [
                  Row(
                    children: [
                      if (onBack != null)
                        NeoIconButton(
                          icon: Icons.arrow_back,
                          onTap: onBack!,
                          tooltip: context.tr('common.back'),
                        ),
                      const Spacer(),
                      if (progress != null)
                        NeoStepDots(current: progress!.$1, total: progress!.$2),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: SizedBox(
                      height: 40,
                      width: 180,
                      child: SvgPicture.asset(
                        'assets/images/omundu_logo_horizontal.svg',
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  if ((step ?? '').isNotEmpty)
                    Text(
                      step!.toUpperCase(),
                      textAlign: TextAlign.center,
                      style: NeoText.eyebrow,
                    ),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'Outfit',
                      fontWeight: FontWeight.w800,
                      fontSize: 24,
                      height: 1.15,
                      color: NeoColors.ink,
                    ),
                  ),
                  if ((subtitle ?? '').isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      subtitle!,
                      textAlign: TextAlign.center,
                      style: NeoText.muted.copyWith(fontSize: 12.5),
                    ),
                  ],
                  const SizedBox(height: 18),
                  NeoCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: children,
                    ),
                  ),
                  ...belowCard,
                  if (footerText != null && footerActionText != null) ...[
                    const SizedBox(height: 16),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        Text(
                          footerText!,
                          style: NeoText.muted.copyWith(fontSize: 12),
                        ),
                        NeoChip(
                          label: footerActionText!,
                          compact: true,
                          onTap: onFooterAction,
                        ),
                      ],
                    ),
                  ],
                  if (showLegal) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 4,
                      children: [
                        TextButton(
                          onPressed: () =>
                              context.push(RoutePaths.privacyPolicy),
                          child: Text(
                            context.tr('privacy.title'),
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: NeoColors.muted,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => context.push(RoutePaths.termsOfUse),
                          child: Text(
                            context.tr('terms.title'),
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: NeoColors.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class NeoStepDots extends StatelessWidget {
  const NeoStepDots({super.key, required this.current, required this.total});

  final int current;
  final int total;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 1; i <= total; i++)
        AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: i == current ? 24 : 8,
          height: 8,
          decoration: BoxDecoration(
            color: i <= current ? NeoColors.primary : NeoColors.edge,
            borderRadius: BorderRadius.circular(999),
            boxShadow: [
              BoxShadow(
                color: i <= current ? NeoColors.ledgeBlue : NeoColors.ledge,
                offset: const Offset(0, 2),
              ),
            ],
          ),
        ),
    ],
  );
}

/// Encadré message (erreur ou info) des écrans d’authentification.
class NeoAuthError extends StatelessWidget {
  const NeoAuthError(this.message, {super.key, this.info = false});

  final String message;
  final bool info;

  @override
  Widget build(BuildContext context) {
    final color = info ? NeoColors.primary : NeoColors.accent;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: info ? NeoColors.blueSoft : NeoColors.orangeSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: info ? NeoColors.blueEdge : NeoColors.orangeEdge,
          width: 2,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            info ? Icons.info_outline : Icons.error_outline,
            size: 17,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: NeoText.body.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
                fontSize: 11.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
