import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../core/layout/responsive.dart';
import '../../../../core/theme/app_colors.dart';
import '../training_tokens.dart';
import 'text_markdown_body.dart';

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
      child: DecoratedBox(
        decoration: TrainingTokens.editorialCardDecoration(
          backgroundColor:
              isDark ? AppColors.surfaceDark : AppColors.surface,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: context.pageHorizontalPadding,
            vertical: 32,
          ),
          child: TextMarkdownBody(
            data: content,
            onLinkLaunchFailed: onLinkLaunchFailed,
          ),
        ),
      ),
    );
  }
}
