import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../core/layout/responsive.dart';
import '../../../core/platform/ios_webkit.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';

/// Editorial daily quote card for the home dashboard.
class DailyQuoteCard extends StatelessWidget {
  const DailyQuoteCard({
    super.key,
    required this.quote,
    this.author,
    this.currentIndex = 0,
    this.quoteCount = 1,
    this.onPrevious,
    this.onNext,
  });

  final String quote;
  final String? author;
  final int currentIndex;
  final int quoteCount;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  bool get _hasMultipleQuotes => quoteCount > 1;

  @override
  Widget build(BuildContext context) {
    final horizontal = context.pageHorizontalPadding;
    final lite = isIosWebKitBrowser;

    return Padding(
      padding: EdgeInsets.fromLTRB(horizontal, 14, horizontal, 6),
      child: GestureDetector(
        onHorizontalDragEnd: _hasMultipleQuotes
            ? (details) {
                final velocity = details.primaryVelocity ?? 0;
                if (velocity < -180) {
                  onNext?.call();
                } else if (velocity > 180) {
                  onPrevious?.call();
                }
              }
            : null,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            color: lite ? AppColors.surface : null,
            gradient: lite
                ? null
                : LinearGradient(
                    colors: [
                      AppColors.integrity.withValues(alpha: 0.10),
                      AppColors.surface,
                      AppColors.backgroundWarm,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    stops: const [0, 0.55, 1],
                  ),
            border: Border.all(
              color: AppColors.integrity.withValues(alpha: 0.18),
            ),
            boxShadow: lite
                ? null
                : [
                    BoxShadow(
                      color: AppColors.primaryDeep.withValues(alpha: 0.06),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              children: [
                if (!lite)
                  Positioned(
                    left: -18,
                    top: -28,
                    child: Icon(
                      Icons.format_quote_rounded,
                      size: 120,
                      color: AppColors.equality.withValues(alpha: 0.10),
                    ),
                  ),
                Positioned(
                  right: 0,
                  top: 0,
                  bottom: 0,
                  child: Container(
                    width: 4,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.equality,
                          AppColors.equality.withValues(alpha: 0.35),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 20, 26, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.integrity.withValues(
                                alpha: 0.12,
                              ),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: AppColors.integrity.withValues(
                                  alpha: 0.22,
                                ),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.wb_sunny_rounded,
                                  size: 14,
                                  color: AppColors.integrityDark,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  tr('home.quote_label').toUpperCase(),
                                  style: AppTextStyles.labelSmall.copyWith(
                                    color: AppColors.integrityDark,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.1,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_hasMultipleQuotes) ...[
                            const Spacer(),
                            Text(
                              tr(
                                'home.quote_position',
                                namedArgs: {
                                  'current': '${currentIndex + 1}',
                                  'total': '$quoteCount',
                                },
                              ),
                              style: AppTextStyles.labelSmall.copyWith(
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 16),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 320),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        transitionBuilder: (child, animation) => FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0.04, 0),
                              end: Offset.zero,
                            ).animate(animation),
                            child: child,
                          ),
                        ),
                        child: Column(
                          key: ValueKey('quote-$currentIndex-$quote'),
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              quote,
                              style: AppTextStyles.titleLarge.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w700,
                                height: 1.42,
                                letterSpacing: -0.2,
                              ),
                            ),
                            if (author != null &&
                                author!.trim().isNotEmpty) ...[
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Container(
                                    width: 28,
                                    height: 2,
                                    decoration: BoxDecoration(
                                      color: AppColors.equality,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      author!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.bodyMedium.copyWith(
                                        color: AppColors.textSecondary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (_hasMultipleQuotes) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            _QuoteNavButton(
                              icon: Icons.chevron_left_rounded,
                              label: tr('home.quote_previous'),
                              onPressed: onPrevious,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(quoteCount, (index) {
                                  final active = index == currentIndex;
                                  return AnimatedContainer(
                                    duration: const Duration(milliseconds: 220),
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 2,
                                    ),
                                    width: active ? 12 : 4,
                                    height: 4,
                                    decoration: BoxDecoration(
                                      color: active
                                          ? AppColors.integrity
                                          : AppColors.integrity.withValues(
                                              alpha: 0.22,
                                            ),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  );
                                }),
                              ),
                            ),
                            const SizedBox(width: 6),
                            _QuoteNavButton(
                              icon: Icons.chevron_right_rounded,
                              label: tr('home.quote_next'),
                              onPressed: onNext,
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuoteNavButton extends StatelessWidget {
  const _QuoteNavButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: Material(
      color: AppColors.integrity.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 30,
          height: 30,
          child: Icon(icon, color: AppColors.integrityDark, size: 18),
        ),
      ),
    ),
  );
}
