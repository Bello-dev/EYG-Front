import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/access_control.dart';
import '../../../core/auth/admin_biometric_gate.dart';
import '../../../core/auth/admin_pin_service.dart';
import '../../../core/di/current_user_provider.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/layout/responsive.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/main_shell_scaffold.dart';
import '../../../core/widgets/profile_avatar.dart';
import '../../auth/model/user_model.dart';

/// Settings View — user profile + app settings
class SettingsView extends ConsumerWidget {
  const SettingsView({super.key, this.showMainNav = false, this.embeddedInHomeShell = false});

  /// When true, wraps content with the main bottom navigation (standalone route).
  final bool showMainNav;
  final bool embeddedInHomeShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUserAsync = ref.watch(currentUserProvider);
    final currentLanguage = context.locale.languageCode == 'fr'
        ? tr('settings.french')
        : tr('settings.english');
    final canAccessAdmin = currentUserAsync.maybeWhen(
      data: (user) => user != null && AccessControl.hasAdminWorkspace(user),
      orElse: () => false,
    );
    final canAccessSupervisor = currentUserAsync.maybeWhen(
      data: (user) =>
          user != null && AccessControl.hasSupervisorWorkspace(user),
      orElse: () => false,
    );
    final canAccessMentorWorkspace = currentUserAsync.maybeWhen(
      data: (user) => user != null && AccessControl.hasMentorWorkspace(user),
      orElse: () => false,
    );

    final appBar = AppBar(
      title: Text(tr('settings.title')),
      backgroundColor: AppColors.background,
    );
    final body = DecoratedBox(
      decoration: BoxDecoration(
        color: embeddedInHomeShell ? const Color(0xFFF2F5FA) : null,
        gradient: embeddedInHomeShell
            ? null
            : const LinearGradient(
                colors: [
                  AppColors.background,
                  AppColors.surfaceTint,
                  AppColors.backgroundWarm,
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            currentUserAsync.when(
              data: (user) => _ProfileHeader(user: user),
              loading: () => const _ProfileHeader.loading(),
              error: (_, _) => const _ProfileHeader(),
            ),
            const SizedBox(height: 24),

            if (canAccessAdmin || canAccessSupervisor) ...[
              _FullWidthActionSection(
                title:
                    (canAccessAdmin
                            ? tr('settings.admin_space')
                            : tr('settings.supervision_space'))
                        .toUpperCase(),
                items: [
                  if (canAccessAdmin)
                    _SettingsTile(
                      icon: Icons.admin_panel_settings_rounded,
                      title: tr('settings.open_dashboard'),
                      trailing: tr('settings.admin_badge'),
                      onTap: () => context.push(RoutePaths.adminDashboard),
                    ),
                  if (canAccessSupervisor) ...[
                    _SettingsTile(
                      icon: Icons.school_outlined,
                      title: tr('settings.open_my_mentors'),
                      trailing: tr('settings.supervisor_badge'),
                      onTap: () => context.push(RoutePaths.adminMentors),
                    ),
                    _SettingsTile(
                      icon: Icons.groups_outlined,
                      title: tr('settings.open_their_mentees'),
                      trailing: tr('settings.supervisor_badge'),
                      onTap: () => context.push(RoutePaths.adminMentees),
                    ),
                    _SettingsTile(
                      icon: Icons.assignment_outlined,
                      title: tr('settings.open_their_reports'),
                      trailing: tr('settings.supervisor_badge'),
                      onTap: () => context.push(RoutePaths.adminReports),
                    ),
                    _SettingsTile(
                      icon: Icons.edit_note_outlined,
                      title: tr('settings.open_proxy_report'),
                      trailing: tr('settings.supervisor_badge'),
                      onTap: () => context.push(RoutePaths.adminProxyReport),
                    ),
                    _SettingsTile(
                      icon: Icons.flag_outlined,
                      title: tr('settings.open_risk_flags'),
                      trailing: tr('settings.supervisor_badge'),
                      onTap: () => context.push(RoutePaths.adminRisks),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 20),
            ],

            // Settings groups
            _SettingsGroup(
              title: tr('settings.discover_section').toUpperCase(),
              items: [
                _SettingsTile(
                  icon: Icons.storefront_outlined,
                  title: tr('settings.open_shop'),
                  onTap: () => context.push(RoutePaths.shop),
                ),
                _SettingsTile(
                  icon: Icons.event_outlined,
                  title: tr('settings.open_events'),
                  onTap: () => context.push(RoutePaths.events),
                ),
                _SettingsTile(
                  icon: Icons.notifications_outlined,
                  title: tr('settings.notifications'),
                  onTap: () => context.push(RoutePaths.notifications),
                ),
                if (canAccessMentorWorkspace)
                  _SettingsTile(
                    icon: Icons.assessment_outlined,
                    title: tr('settings.my_reports'),
                    onTap: () => context.push(RoutePaths.reports),
                  ),
              ],
            ),
            const SizedBox(height: 20),

            _SettingsGroup(
              title: tr('settings.app_section').toUpperCase(),
              items: [
                _SettingsTile(
                  icon: Icons.password_rounded,
                  title: tr('v2.password_settings'),
                  onTap: () => context.push(RoutePaths.passwordSettings),
                ),
                _SettingsTile(
                  icon: Icons.language_rounded,
                  title: tr('settings.language'),
                  trailing: currentLanguage,
                  onTap: () => _showLanguagePicker(context),
                ),
                _SettingsTile(
                  icon: Icons.dark_mode_outlined,
                  title: tr('settings.appearance'),
                  trailing: tr('settings.appearance_light'),
                  onTap: () {},
                ),
              ],
            ),
            const SizedBox(height: 20),

            _SettingsGroup(
              title: tr('settings.privacy_section').toUpperCase(),
              items: [
                _SettingsTile(
                  icon: Icons.privacy_tip_outlined,
                  title: tr('settings.privacy_policy'),
                  onTap: () => context.push(RoutePaths.privacyPolicy),
                ),
                _SettingsTile(
                  icon: Icons.description_outlined,
                  title: tr('settings.terms_of_use'),
                  onTap: () => context.push(RoutePaths.termsOfUse),
                ),
                _SettingsTile(
                  icon: Icons.person_remove_outlined,
                  title: tr('settings.delete_account'),
                  onTap: () => context.push(RoutePaths.deleteAccount),
                ),
              ],
            ),
            const SizedBox(height: 20),

            _SettingsGroup(
              title: tr('settings.support_section').toUpperCase(),
              items: [
                _SettingsTile(
                  icon: Icons.help_outline_rounded,
                  title: tr('settings.help_faq'),
                  onTap: () {},
                ),
                _SettingsTile(
                  icon: Icons.feedback_outlined,
                  title: tr('settings.send_feedback'),
                  onTap: () {},
                ),
                _SettingsTile(
                  icon: Icons.info_outline_rounded,
                  title: tr('settings.about'),
                  onTap: () {},
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Logout
            SizedBox(
              width: double.infinity,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: context.pageHorizontalPadding,
                ),
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: Text(tr('settings.logout_title')),
                        content: Text(tr('settings.logout_message')),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: Text(tr('settings.cancel')),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.empowerment,
                            ),
                            child: Text(tr('settings.logout')),
                          ),
                        ],
                      ),
                    );
                    if (confirmed == true) {
                      await ref.read(adminBiometricGateProvider).lock();
                      ref.read(adminPinServiceProvider).clearStepUp();
                      await ref.read(authStateProvider.notifier).logout();
                      if (context.mounted) {
                        context.go(RoutePaths.onboarding);
                      }
                    }
                  },
                  icon: const Icon(Icons.logout_rounded),
                  label: Text(tr('settings.logout')),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.empowerment,
                    side: const BorderSide(color: AppColors.empowerment),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );

    if (embeddedInHomeShell) {
      return body;
    }

    if (showMainNav) {
      return MainShellScaffold(appBar: appBar, body: body, bottomNavIndex: 3);
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: appBar,
      body: body,
    );
  }

  Future<void> _showLanguagePicker(BuildContext context) async {
    final selectedCode = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        final currentCode = context.locale.languageCode;
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              context.pageHorizontalPadding,
              20,
              context.pageHorizontalPadding,
              24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('settings.language_dialog_title'),
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  tr('settings.language_dialog_subtitle'),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 18),
                _LanguageOption(
                  label: tr('settings.english'),
                  subtitle: tr('settings.english'),
                  selected: currentCode == 'en',
                  onTap: () => Navigator.pop(sheetContext, 'en'),
                ),
                const SizedBox(height: 10),
                _LanguageOption(
                  label: tr('settings.french'),
                  subtitle: tr('settings.french'),
                  selected: currentCode == 'fr',
                  onTap: () => Navigator.pop(sheetContext, 'fr'),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (selectedCode == null) return;
    if (!context.mounted) return;
    await context.setLocale(Locale(selectedCode));
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({this.user});

  const _ProfileHeader.loading() : user = null;

  final UserModel? user;

  @override
  Widget build(BuildContext context) {
    final displayName = ProfileAvatar.displayNameForUser(user);
    final hasName = displayName != tr('home.header_fallback_name');
    final locationLabel = [
      user?.city ?? '',
      user?.countryCode ?? '',
    ].where((value) => value.isNotEmpty).join(', ');

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.symmetric(
          horizontal: BorderSide(
            color: AppColors.primary.withValues(alpha: 0.08),
          ),
        ),
      ),
      child: InkWell(
        onTap: () => context.push(RoutePaths.editProfile),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: context.pageHorizontalPadding,
            vertical: 18,
          ),
          child: Row(
            children: [
              if (user == null)
                const ProfileAvatar.loading(size: 64)
              else
                ProfileAvatar(
                  size: 64,
                  photoUrl: user?.photoUrl,
                  initials: ProfileAvatar.initialsForUser(user),
                ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (hasName) ...[
                      Text(
                        displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 2),
                    ],
                    if (locationLabel.isNotEmpty) ...[
                      Text(
                        locationLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 2),
                    ],
                    Text(
                      tr('settings.edit_profile'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: hasName
                            ? AppColors.textSecondary
                            : AppColors.textPrimary,
                        fontWeight: hasName ? FontWeight.w600 : FontWeight.w900,
                        fontSize: hasName ? 13 : 16,
                      ),
                    ),
                    if (!hasName) ...[
                      const SizedBox(height: 4),
                      Text(
                        tr('settings.edit_profile_subtitle'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FullWidthActionSection extends StatelessWidget {
  const _FullWidthActionSection({required this.title, required this.items});

  final String title;
  final List<_SettingsTile> items;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: double.infinity,
        margin: EdgeInsets.zero,
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.04),
          border: Border(
            top: BorderSide(color: AppColors.primary.withValues(alpha: 0.08)),
            bottom: BorderSide(
              color: AppColors.primary.withValues(alpha: 0.08),
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                context.pageHorizontalPadding,
                14,
                context.pageHorizontalPadding,
                10,
              ),
              child: Text(
                title,
                style: const TextStyle(
                  color: AppColors.primaryDark,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                ),
              ),
            ),
            Divider(
              height: 1,
              color: AppColors.primary.withValues(alpha: 0.08),
            ),
            for (int i = 0; i < items.length; i++) ...[
              items[i],
              if (i < items.length - 1)
                Divider(
                  height: 1,
                  indent: 0,
                  color: AppColors.primary.withValues(alpha: 0.08),
                ),
            ],
          ],
        ),
      ),
    ],
  );
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.title, required this.items});
  final String title;
  final List<_SettingsTile> items;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: EdgeInsets.fromLTRB(
          context.pageHorizontalPadding,
          0,
          context.pageHorizontalPadding,
          8,
        ),
        child: Text(
          title,
          style: const TextStyle(
            color: AppColors.primaryDark,
            fontSize: 12,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
          ),
        ),
      ),
      DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border(
            top: BorderSide(color: AppColors.primary.withValues(alpha: 0.08)),
            bottom: BorderSide(
              color: AppColors.primary.withValues(alpha: 0.08),
            ),
          ),
        ),
        child: Column(
          children: [
            for (int i = 0; i < items.length; i++) ...[
              items[i],
              if (i < items.length - 1)
                Divider(
                  height: 1,
                  indent: 0,
                  color: AppColors.primary.withValues(alpha: 0.08),
                ),
            ],
          ],
        ),
      ),
    ],
  );
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    this.trailing,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: ListTile(
      contentPadding: EdgeInsets.symmetric(
        horizontal: context.pageHorizontalPadding,
      ),
      leading: Icon(icon, color: AppColors.primary, size: 22),
      title: Text(
        title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
      trailing: trailing != null
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.sizeOf(context).width < 380 ? 72 : 120,
                  ),
                  child: Text(
                    trailing!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textSecondary,
                ),
              ],
            )
          : const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textSecondary,
            ),
      onTap: onTap,
    ),
  );
}

class _LanguageOption extends StatelessWidget {
  const _LanguageOption({
    required this.label,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(20),
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: selected
            ? AppColors.primary.withValues(alpha: 0.08)
            : AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.3)
              : AppColors.primary.withValues(alpha: 0.08),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            selected
                ? Icons.radio_button_checked_rounded
                : Icons.radio_button_off_rounded,
            color: selected ? AppColors.primary : AppColors.textSecondary,
          ),
        ],
      ),
    ),
  );
}
