import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/layout/responsive.dart';
import '../../../core/theme/app_colors.dart';
import 'package:omundu/core/neo/neo_page.dart';

class PrivacyPolicyView extends StatelessWidget {
  const PrivacyPolicyView({super.key});

  static final Uri _publicPolicy = Uri.parse(
    'https://backend.educateyounggirls.org/privacy/',
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF2F5FA),
    appBar: NeoAppBar(eyebrow: 'Mon compte', title: Text(tr('privacy.title'))),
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
                  tr('privacy.heading'),
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  tr('privacy.updated'),
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 18),
                _PolicySection(
                  title: tr('privacy.controller_title'),
                  body: tr('privacy.controller_body'),
                ),
                _PolicySection(
                  title: tr('privacy.data_title'),
                  body: tr('privacy.data_body'),
                ),
                _PolicySection(
                  title: tr('privacy.purposes_title'),
                  body: tr('privacy.purposes_body'),
                ),
                _PolicySection(
                  title: tr('privacy.children_title'),
                  body: tr('privacy.children_body'),
                ),
                _PolicySection(
                  title: tr('privacy.providers_title'),
                  body: tr('privacy.providers_body'),
                ),
                _PolicySection(
                  title: tr('privacy.retention_title'),
                  body: tr('privacy.retention_body'),
                ),
                _PolicySection(
                  title: tr('privacy.rights_title'),
                  body: tr('privacy.rights_body'),
                ),
                _PolicySection(
                  title: tr('privacy.grounds_title'),
                  body: tr('privacy.grounds_body'),
                ),
                _PolicySection(
                  title: tr('privacy.permissions_title'),
                  body: tr('privacy.permissions_body'),
                ),
                _PolicySection(
                  title: tr('privacy.offline_title'),
                  body: tr('privacy.offline_body'),
                ),
                _PolicySection(
                  title: tr('privacy.recipients_title'),
                  body: tr('privacy.recipients_body'),
                ),
                _PolicySection(
                  title: tr('privacy.complaints_title'),
                  body: tr('privacy.complaints_body'),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => launchUrl(
                      _publicPolicy,
                      mode: LaunchMode.externalApplication,
                    ),
                    icon: const Icon(Icons.open_in_new_rounded),
                    label: Text(tr('privacy.open_public_version')),
                  ),
                ),
                const SizedBox(height: 12),
                const SelectableText(
                  'info@educateyounggirls.org',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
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

class _PolicySection extends StatelessWidget {
  const _PolicySection({required this.title, required this.body});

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
