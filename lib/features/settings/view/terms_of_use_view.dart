import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:omundu/core/neo/neo_page.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/layout/responsive.dart';
import '../../../core/theme/app_colors.dart';

class TermsOfUseView extends StatelessWidget {
  const TermsOfUseView({super.key});

  static final Uri _publicTerms = Uri.parse(
    'https://backend.educateyounggirls.org/terms/',
  );

  static const _sections = <String>[
    'operator',
    'purpose',
    'age',
    'account',
    'accuracy',
    'conduct',
    'safeguarding',
    'learning',
    'content',
    'offline',
    'availability',
    'suspension',
    'liability',
    'changes',
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF2F5FA),
    appBar: NeoAppBar(eyebrow: 'Mon compte', title: Text(tr('terms.title'))),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          context.pageHorizontalPadding,
          20,
          context.pageHorizontalPadding,
          40,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('terms.heading'),
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  tr('terms.updated'),
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 18),
                for (var index = 0; index < _sections.length; index++)
                  _TermsSection(
                    title: tr(
                      'terms.${_sections[index]}_title',
                      namedArgs: {'number': '${index + 1}'},
                    ),
                    body: tr('terms.${_sections[index]}_body'),
                  ),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => launchUrl(
                      _publicTerms,
                      mode: LaunchMode.externalApplication,
                    ),
                    icon: const Icon(Icons.open_in_new_rounded),
                    label: Text(tr('terms.open_public_version')),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _TermsSection extends StatelessWidget {
  const _TermsSection({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: AppColors.primaryDark,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          body,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 15,
            height: 1.55,
          ),
        ),
      ],
    ),
  );
}
