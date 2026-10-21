import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/auth/access_control.dart';
import '../../../core/auth/admin_biometric_gate.dart';
import '../../../core/auth/admin_pin_service.dart';
import '../../../core/di/current_user_provider.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/neo/neo.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/profile_avatar.dart';
import '../../auth/model/user_model.dart';

const _supportEmail = 'contact@educateyounggirls.org';
const _website = 'https://educateyounggirls.org';

/// Paramètres 3D : profil, découverte, compte, confidentialité, support, déconnexion.
class SettingsView extends ConsumerWidget {
  const SettingsView({
    super.key,
    this.showMainNav = false,
    this.embeddedInHomeShell = false,
  });

  final bool showMainNav;
  final bool embeddedInHomeShell;

  Future<void> _mail(BuildContext context, String subject) async {
    final uri = Uri(
      scheme: 'mailto',
      path: _supportEmail,
      query: 'subject=${Uri.encodeComponent(subject)}',
    );
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      showMaquetteToast(
        context,
        context.tr(
          'settings.contact_email',
          namedArgs: {'email': _supportEmail},
        ),
        icon: Icons.mail_outline,
      );
    }
  }

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final confirmed = await showNeoConfirm(
      context,
      title: tr('settings.logout_title'),
      message: tr('settings.logout_message'),
      confirmLabel: tr('settings.logout'),
      cancelLabel: tr('settings.cancel'),
      danger: true,
    );
    if (!confirmed) return;
    await ref.read(adminBiometricGateProvider).lock();
    ref.read(adminPinServiceProvider).clearStepUp();
    await ref.read(authStateProvider.notifier).logout();
    if (context.mounted) context.go(RoutePaths.onboarding);
  }

  Future<void> _pickLanguage(BuildContext context) async {
    final current = context.locale.languageCode;
    final picked = await showMaquetteDrawer<String>(
      context,
      builder: (ctx) => MaquetteDrawerCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            NeoDrawerHeader(
              eyebrow: 'Langue',
              eyebrowColor: NeoColors.primary,
              title: tr('settings.language_dialog_title'),
              message: tr('settings.language_dialog_subtitle'),
            ),
            NeoRadioTile(
              label: tr('settings.french'),
              selected: current == 'fr',
              onTap: () => Navigator.pop(ctx, 'fr'),
            ),
            const SizedBox(height: 8),
            NeoRadioTile(
              label: tr('settings.english'),
              selected: current == 'en',
              onTap: () => Navigator.pop(ctx, 'en'),
            ),
          ],
        ),
      ),
    );
    if (picked == null || !context.mounted) return;
    await context.setLocale(Locale(picked));
  }

  void _about(BuildContext context) {
    showMaquetteDrawer<void>(
      context,
      builder: (ctx) => MaquetteDrawerCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            NeoDrawerHeader(
              eyebrow: context.tr('settings.about'),
              eyebrowColor: NeoColors.primary,
              title: 'Omundu',
            ),
            Text(context.tr('settings.about_description'), style: NeoText.body),
            const SizedBox(height: 12),
            NeoChip(
              label: 'educateyounggirls.org',
              icon: Icons.public,
              wide: true,
              onTap: () => launchUrl(
                Uri.parse(_website),
                mode: LaunchMode.externalApplication,
              ),
            ),
            const SizedBox(height: 8),
            NeoChip(
              label: _supportEmail,
              icon: Icons.mail_outline,
              wide: true,
              onTap: () => _mail(ctx, 'Omundu'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider).valueOrNull;
    final mentorWorkspace =
        user != null && AccessControl.hasMentorWorkspace(user);
    final ownTraining =
        user != null && AccessControl.showsOwnTrainingEntry(user);
    final language = context.locale.languageCode == 'fr'
        ? tr('settings.french')
        : tr('settings.english');

    Widget group(String title, List<Widget> rows) => NeoCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: NeoText.eyebrow.copyWith(color: NeoColors.primary),
          ),
          const SizedBox(height: 2),
          for (var i = 0; i < rows.length; i++) rows[i],
        ],
      ),
    );
    Widget row(
      IconData icon,
      String title,
      VoidCallback onTap, {
      String? value,
      bool last = false,
    }) => NeoListRow(
      leading: Icon(icon, size: 21, color: NeoColors.primary),
      title: title,
      trailing: value == null
          ? null
          : Text(
              value,
              style: NeoText.muted.copyWith(fontWeight: FontWeight.w700),
            ),
      showDivider: !last,
      onTap: onTap,
    );

    final children = <Widget>[
      _ProfileCard(user: user),
      group(tr('settings.discover_section'), [
        row(
          Icons.storefront_outlined,
          tr('settings.open_shop'),
          () => context.push(RoutePaths.shop),
        ),
        row(
          Icons.event_outlined,
          tr('settings.open_events'),
          () => context.push(RoutePaths.events),
        ),
        if (ownTraining)
          row(
            Icons.school_outlined,
            tr('settings.my_training'),
            () => context.push(RoutePaths.formationMap),
          ),
        row(
          Icons.notifications_outlined,
          tr('settings.notifications'),
          () => context.push(RoutePaths.notifications),
          last: !mentorWorkspace,
        ),
        if (mentorWorkspace)
          row(
            Icons.assessment_outlined,
            tr('settings.my_reports'),
            () => context.go('${RoutePaths.home}?tab=reports'),
            last: true,
          ),
      ]),
      group(tr('settings.app_section'), [
        row(
          Icons.password_rounded,
          tr('v2.password_settings'),
          () => context.push(RoutePaths.passwordSettings),
        ),
        row(
          Icons.language_rounded,
          tr('settings.language'),
          () => _pickLanguage(context),
          value: language,
          last: true,
        ),
      ]),
      group(tr('settings.privacy_section'), [
        row(
          Icons.privacy_tip_outlined,
          tr('settings.privacy_policy'),
          () => context.push(RoutePaths.privacyPolicy),
        ),
        row(
          Icons.description_outlined,
          tr('settings.terms_of_use'),
          () => context.push(RoutePaths.termsOfUse),
        ),
        row(
          Icons.person_remove_outlined,
          tr('settings.delete_account'),
          () => context.push(RoutePaths.deleteAccount),
          last: true,
        ),
      ]),
      group(tr('settings.support_section'), [
        row(
          Icons.help_outline_rounded,
          tr('settings.help_faq'),
          () => _mail(context, 'Omundu · Besoin d’aide'),
        ),
        row(
          Icons.feedback_outlined,
          tr('settings.send_feedback'),
          () => _mail(context, 'Omundu · Mon avis'),
        ),
        row(
          Icons.info_outline_rounded,
          tr('settings.about'),
          () => _about(context),
          last: true,
        ),
      ]),
      LedgeButton(
        expand: true,
        icon: Icons.logout_rounded,
        label: tr('settings.logout'),
        onPressed: () => _logout(context, ref),
      ),
    ];

    if (embeddedInHomeShell) {
      return ListView(
        padding: MaquetteLayout.scrollPaddingFor(context),
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(height: MaquetteLayout.sectionGap),
            children[i],
          ],
        ],
      );
    }
    return NeoPageScaffold(
      eyebrow: 'Mon compte',
      title: tr('settings.title'),
      navIndex: 3,
      showNav: showMainNav,
      children: children,
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({this.user});

  final UserModel? user;

  @override
  Widget build(BuildContext context) {
    final name = ProfileAvatar.displayNameForUser(user);
    final hasName = name != tr('home.header_fallback_name');
    final place = [
      user?.city ?? '',
      user?.countryCode ?? '',
    ].where((v) => v.isNotEmpty).join(', ');
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => context.push(RoutePaths.editProfile),
      child: NeoCard(
        child: Row(
          children: [
            if (user == null)
              const ProfileAvatar.loading(size: 58)
            else
              ProfileAvatar(
                size: 58,
                photoUrl: user?.photoUrl,
                initials: ProfileAvatar.initialsForUser(user),
              ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hasName ? name : tr('settings.edit_profile'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: NeoText.heading,
                  ),
                  if (user != null)
                    Text(
                      user!.role.label,
                      style: NeoText.muted.copyWith(
                        color: NeoColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  if (place.isNotEmpty) Text(place, style: NeoText.muted),
                  Text(
                    hasName
                        ? tr('settings.edit_profile')
                        : tr('settings.edit_profile_subtitle'),
                    maxLines: 2,
                    style: NeoText.muted,
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: NeoColors.faint),
          ],
        ),
      ),
    );
  }
}
