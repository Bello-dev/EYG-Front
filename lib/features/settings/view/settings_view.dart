import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:provider/provider.dart';
import 'package:mentor_her/core/routes/app_routes.dart';
import 'package:mentor_her/features/settings/viewmodel/settings_viewmodel.dart';

/// Settings View
///
/// Displays user profile settings, certification, app preferences,
/// account & security, and support options.
/// Reads state from SettingsViewModel provided above in the widget tree.
class SettingsView extends StatefulWidget {
  const SettingsView({super.key});

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  @override
  void initState() {
    super.initState();
    // Load settings on first build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SettingsViewModel>().loadSettings();
    });
  }

  void _onEditProfile() {
    Navigator.pushNamed(context, AppRoutes.profileSetup);
  }

  void _onDownloadCertificate() {
    final vm = context.read<SettingsViewModel>();
    vm.downloadCertificate().then((success) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              success
                  ? tr('settings.downloading_certificate')
                  : tr('settings.download_failed'),
            ),
          ),
        );
      }
    });
  }

  void _onCertificationDetails() {
    Navigator.pushNamed(context, AppRoutes.certificationDetails);
  }

  void _onChangeName() {
    Navigator.pushNamed(context, AppRoutes.editName);
  }

  void _onChangePhone() {
    Navigator.pushNamed(context, AppRoutes.editPhone);
  }

  void _onChangeEmail() {
    Navigator.pushNamed(context, AppRoutes.editEmail);
  }

  void _onChangeLocation() {
    Navigator.pushNamed(context, AppRoutes.editLocation);
  }

  void _onChangePassword() {
    Navigator.pushNamed(context, AppRoutes.changePassword);
  }

  void _onLogOut() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(tr('settings.logout_title')),
        content: Text(tr('settings.logout_message')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              tr('settings.cancel'),
              style: const TextStyle(color: Colors.blueGrey),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              final vm = context.read<SettingsViewModel>();
              vm.logOut().then((_) {
                if (mounted) {
                  Navigator.pushNamedAndRemoveUntil(
                    context,
                    AppRoutes.login,
                    (route) => false,
                  );
                }
              });
            },
            child: Text(
              tr('settings.logout'),
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  void _onHelpCenter() {
    Navigator.pushNamed(context, AppRoutes.helpCenter);
  }

  void _onContactUs() {
    Navigator.pushNamed(context, AppRoutes.contactUs);
  }

  void _onLanguageChange() {
    final vm = context.read<SettingsViewModel>();
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                tr('settings.select_language'),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                title: const Text('English'),
                trailing: vm.language == 'English'
                    ? const Icon(Icons.check, color: Color(0xFF2CB5EA))
                    : null,
                onTap: () {
                  vm.setLanguage('English');
                  Navigator.pop(ctx);
                },
              ),
              ListTile(
                title: const Text('French'),
                trailing: vm.language == 'French'
                    ? const Icon(Icons.check, color: Color(0xFF2CB5EA))
                    : null,
                onTap: () {
                  vm.setLanguage('French');
                  Navigator.pop(ctx);
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SettingsViewModel>();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(height: 16),

              // ── Title ──
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  tr('settings.title'),
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                ),
              ),

              const SizedBox(height: 16),

              // ── Profile Header ──────────────────────────────────────────
              _ProfileHeader(
                name: vm.userName,
                location: vm.userLocation,
                isCertified: vm.isCertified,
                onEdit: _onEditProfile,
              ),

              const SizedBox(height: 24),

              // ── Profile Settings ────────────────────────────────────────
              _SectionCard(
                title: tr('settings.profile_settings'),
                children: [
                  _SettingsTile(
                    icon: Icons.person_outline,
                    label: tr('settings.name'),
                    value: vm.userName,
                    onTap: _onChangeName,
                  ),
                  _SettingsDivider(),
                  _SettingsTile(
                    icon: Icons.phone_outlined,
                    label: tr('settings.phone'),
                    value: vm.userPhone,
                    onTap: _onChangePhone,
                  ),
                  _SettingsDivider(),
                  _SettingsTile(
                    icon: Icons.email_outlined,
                    label: tr('settings.email'),
                    value: vm.userEmail,
                    onTap: _onChangeEmail,
                  ),
                  _SettingsDivider(),
                  _SettingsTile(
                    icon: Icons.location_on_outlined,
                    label: tr('settings.location'),
                    value: vm.userRegion,
                    onTap: _onChangeLocation,
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // ── Certification ───────────────────────────────────────────
              _SectionCard(
                title: tr('settings.certification'),
                children: [
                  _SettingsTile(
                    icon: Icons.download_outlined,
                    label: tr('settings.download_certificate'),
                    onTap: _onDownloadCertificate,
                  ),
                  _SettingsDivider(),
                  _SettingsTile(
                    icon: Icons.info_outline,
                    label: tr('settings.certification_details'),
                    onTap: _onCertificationDetails,
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // ── App Preferences ─────────────────────────────────────────
              _SectionCard(
                title: tr('settings.app_preferences'),
                children: [
                  _SettingsToggleTile(
                    icon: Icons.dark_mode_outlined,
                    label: tr('settings.dark_mode'),
                    value: vm.darkMode,
                    onChanged: (v) => vm.setDarkMode(v),
                  ),
                  _SettingsDivider(),
                  _SettingsToggleTile(
                    icon: Icons.notifications_outlined,
                    label: tr('settings.push_notifications'),
                    value: vm.pushNotifications,
                    onChanged: (v) => vm.setPushNotifications(v),
                  ),
                  _SettingsDivider(),
                  _SettingsToggleTile(
                    icon: Icons.download_for_offline_outlined,
                    label: tr('settings.offline_downloads'),
                    value: vm.offlineDownloads,
                    onChanged: (v) => vm.setOfflineDownloads(v),
                  ),
                  _SettingsDivider(),
                  _SettingsTile(
                    icon: Icons.language,
                    label: tr('settings.language'),
                    valueWidget: Row(
                      children: [
                        Text(
                          vm.language,
                          style: const TextStyle(
                            color: Color(0xFF2CB5EA),
                            fontWeight: FontWeight.w500,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.chevron_right,
                          color: Colors.grey,
                          size: 20,
                        ),
                      ],
                    ),
                    onTap: _onLanguageChange,
                    showArrow: false,
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // ── Account & Security ──────────────────────────────────────
              _SectionCard(
                title: tr('settings.account_security'),
                children: [
                  _SettingsTile(
                    icon: Icons.lock_outline,
                    label: tr('settings.change_password'),
                    onTap: _onChangePassword,
                  ),
                  _SettingsDivider(),
                  _SettingsTile(
                    icon: Icons.logout,
                    iconColor: Colors.red,
                    label: tr('settings.log_out'),
                    labelColor: Colors.red,
                    onTap: _onLogOut,
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // ── Support ─────────────────────────────────────────────────
              _SectionCard(
                title: tr('settings.support'),
                children: [
                  _SettingsTile(
                    icon: Icons.help_outline,
                    label: tr('settings.help_center'),
                    onTap: _onHelpCenter,
                  ),
                  _SettingsDivider(),
                  _SettingsTile(
                    icon: Icons.headset_mic_outlined,
                    label: tr('settings.contact_us'),
                    onTap: _onContactUs,
                  ),
                ],
              ),

              const SizedBox(height: 32),

              // ── Footer ──────────────────────────────────────────────────
              Column(
                children: [
                  Text(
                    tr('settings.version'),
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade400,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'MENTORHER CAMEROON',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade400,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Sub-widgets ─────────────────────────────────────────────────────────────

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.name,
    required this.location,
    required this.isCertified,
    required this.onEdit,
  });

  final String name;
  final String location;
  final bool isCertified;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Stack(
          children: [
            CircleAvatar(
              radius: 52,
              backgroundColor: Colors.brown.shade200,
              backgroundImage: const AssetImage('assets/images/placeholder_avatar.png'),
            ),
            Positioned(
              bottom: 2,
              right: 2,
              child: GestureDetector(
                onTap: onEdit,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(
                    color: Color(0xFF2CB5EA),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.edit, color: Colors.white, size: 16),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          name,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        const SizedBox(height: 6),
        if (isCertified)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F7FD),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Icon(Icons.verified, color: Color(0xFF2CB5EA), size: 16),
                SizedBox(width: 6),
                Text(
                  'Certified Mentor',
                  style: TextStyle(
                    color: Color(0xFF2CB5EA),
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 8),
        Text(
          location,
          style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(children: children),
          ),
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.label,
    this.value,
    this.valueWidget,
    this.onTap,
    this.iconColor,
    this.labelColor,
    this.showArrow = true,
  });

  final IconData icon;
  final String label;
  final String? value;
  final Widget? valueWidget;
  final VoidCallback? onTap;
  final Color? iconColor;
  final Color? labelColor;
  final bool showArrow;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: (iconColor ?? const Color(0xFF2CB5EA)).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                color: iconColor ?? const Color(0xFF2CB5EA),
                size: 20,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: labelColor ?? Colors.black,
                    ),
                  ),
                  if (value != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      value!,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (valueWidget != null) valueWidget!,
            if (showArrow && valueWidget == null)
              Icon(Icons.chevron_right, color: Colors.grey.shade400, size: 20),
          ],
        ),
      ),
    );
  }
}

class _SettingsToggleTile extends StatelessWidget {
  const _SettingsToggleTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFF2CB5EA).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: const Color(0xFF2CB5EA), size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.black,
              ),
            ),
          ),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeThumbColor: Colors.white,
            activeTrackColor: const Color(0xFF2CB5EA),
            inactiveThumbColor: Colors.white,
            inactiveTrackColor: Colors.grey.shade300,
          ),
        ],
      ),
    );
  }
}

class _SettingsDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 1,
      indent: 70,
      endIndent: 16,
      color: Colors.grey.shade100,
    );
  }
}