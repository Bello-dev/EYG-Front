import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_colors.dart';
import 'text_reader_theme.dart';

class TextMarkdownBody extends StatelessWidget {
  const TextMarkdownBody({
    required this.data,
    this.onLinkLaunchFailed,
    super.key,
  });

  final String data;
  final VoidCallback? onLinkLaunchFailed;

  @override
  Widget build(BuildContext context) {
    return MarkdownBody(
      data: data,
      selectable: true,
      styleSheet: TextReaderTheme.styleSheet(context),
      onTapLink: (text, href, title) => _handleLinkTap(context, href),
      bulletBuilder: (parameters) {
        if (parameters.style == BulletStyle.orderedList) {
          return Padding(
            padding: const EdgeInsets.only(right: 8, bottom: 8),
            child: Text(
              '${parameters.index + 1}.',
              style: TextReaderTheme.styleSheet(context).listBullet,
            ),
          );
        }
        return Padding(
          padding: const EdgeInsets.only(right: 8, bottom: 8),
          child: Text(
            '•',
            style: TextReaderTheme.styleSheet(context).listBullet?.copyWith(
                  color: AppColors.integrity,
                  fontSize: 20,
                  height: 1.2,
                ),
          ),
        );
      },
    );
  }

  Future<void> _handleLinkTap(BuildContext context, String? href) async {
    if (href == null || href.trim().isEmpty) {
      return;
    }
    final uri = Uri.tryParse(href.trim());
    if (uri == null) {
      onLinkLaunchFailed?.call();
      return;
    }
    final canLaunch = await canLaunchUrl(uri);
    if (!canLaunch) {
      onLinkLaunchFailed?.call();
      return;
    }
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched) {
      onLinkLaunchFailed?.call();
    }
  }
}
