import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../core/layout/responsive.dart';
import '../../../../core/theme/app_colors.dart';
import '../training_tokens.dart';
import 'text_markdown_body.dart';
import 'text_reader_theme.dart';

class TextArticleReader extends StatelessWidget {
  const TextArticleReader({
    required this.markdown,
    this.onLinkLaunchFailed,
    super.key,
  });

  final String markdown;
  final VoidCallback? onLinkLaunchFailed;

  @override
  Widget build(BuildContext context) {
    final content = markdown.trim().isNotEmpty
        ? markdown
        : tr('training.module_no_text');
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SizedBox(
      width: double.infinity,
      child: ColoredBox(
        color: isDark ? AppColors.backgroundDark : const Color(0xFFF5F0E6),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            context.pageHorizontalPadding,
            24,
            context.pageHorizontalPadding,
            36,
          ),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: TextReaderTheme.maxReadingWidth,
              ),
              child: DecoratedBox(
                decoration: TrainingTokens.editorialCardDecoration(
                  backgroundColor: isDark
                      ? AppColors.surfaceDark
                      : const Color(0xFFFFFCF5),
                  borderColor: isDark
                      ? AppColors.dividerDark
                      : const Color(0xFFE7DDC9),
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: context.isCompactWidth ? 20 : 32,
                    vertical: context.isCompactWidth ? 24 : 36,
                  ),
                  child: TextMarkdownBody(
                    data: content,
                    onLinkLaunchFailed: onLinkLaunchFailed,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
