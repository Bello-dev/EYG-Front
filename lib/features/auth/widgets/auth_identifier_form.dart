import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:intl_phone_field/countries.dart';
import 'package:omundu/core/theme/app_colors.dart';
import '../../../core/neo/neo_shapes.dart';

/// How the user wants to receive their verification code.
enum AuthIdentifierChannel { email, phone }

/// Shared contact form for login and registration.
///
/// One method at a time: email (default) or phone, switched with tabs.
/// Phone OTP is shown but not yet available.
class AuthIdentifierForm extends StatelessWidget {
  const AuthIdentifierForm({
    super.key,
    required this.channel,
    required this.onChannelChanged,
    required this.emailController,
    required this.phoneController,
    required this.selectedCountry,
    required this.onOpenCountryPicker,
    required this.onEmailChanged,
    required this.onPhoneChanged,
    required this.hasValidEmail,
    required this.isReviewerEmailEntered,
    required this.reviewerFixedOtp,
    this.fieldRadius = 10,
    this.fieldFillColor = Colors.white,
  });

  /// Flip to `true` when SMS OTP is ready for production.
  static const bool phoneAuthEnabled = false;

  final AuthIdentifierChannel channel;
  final ValueChanged<AuthIdentifierChannel> onChannelChanged;
  final TextEditingController emailController;
  final TextEditingController phoneController;
  final Country selectedCountry;
  final VoidCallback onOpenCountryPicker;
  final ValueChanged<String> onEmailChanged;
  final ValueChanged<String> onPhoneChanged;
  final bool hasValidEmail;
  final bool isReviewerEmailEntered;
  final String reviewerFixedOtp;
  final double fieldRadius;
  final Color fieldFillColor;

  bool get _isEmail => channel == AuthIdentifierChannel.email;
  bool get _phoneEnabled => phoneAuthEnabled;

  InputDecoration _fieldDecoration({
    required String hintText,
    required Widget prefixIcon,
    bool enabled = true,
  }) => InputDecoration(
    hintText: hintText,
    prefixIcon: prefixIcon,
    filled: true,
    fillColor: enabled
        ? fieldFillColor
        : AppColors.grey200.withValues(alpha: 0.7),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
    border: NeoInputBorder(
      borderRadius: BorderRadius.circular(fieldRadius),
      borderSide: const BorderSide(color: Color(0xFFE5EAF2), width: 2),
    ),
    enabledBorder: NeoInputBorder(
      borderRadius: BorderRadius.circular(fieldRadius),
      borderSide: const BorderSide(color: Color(0xFFE5EAF2), width: 2),
    ),
    disabledBorder: NeoInputBorder(
      borderRadius: BorderRadius.circular(fieldRadius),
      borderSide: const BorderSide(color: Color(0xFFE5EAF2), width: 2),
    ),
    focusedBorder: NeoInputBorder(
      borderRadius: BorderRadius.circular(fieldRadius),
      borderSide: const BorderSide(color: AppColors.primary, width: 2),
    ),
  );

  Widget _countryPicker({required bool enabled}) => IgnorePointer(
    ignoring: !enabled,
    child: Opacity(
      opacity: enabled ? 1 : 0.45,
      child: InkWell(
        onTap: enabled ? onOpenCountryPicker : null,
        borderRadius: BorderRadius.circular(fieldRadius),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          decoration: BoxDecoration(
            color: enabled
                ? fieldFillColor
                : AppColors.grey200.withValues(alpha: 0.7),
            border: Border.all(color: const Color(0xFFE5EAF2), width: 2),
            borderRadius: BorderRadius.circular(fieldRadius),
            boxShadow: const [BoxShadow(color: Color(0xFFC5D0E0), offset: Offset(0, 3))],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '+${selectedCountry.dialCode}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _phoneField({required bool enabled}) => TextField(
    key: const Key('authIdentifierPhoneField'),
    controller: phoneController,
    enabled: enabled,
    readOnly: !enabled,
    keyboardType: TextInputType.phone,
    textInputAction: TextInputAction.done,
    autofillHints: enabled ? const [AutofillHints.telephoneNumber] : null,
    decoration:
        _fieldDecoration(
          hintText: tr('auth.phone_hint'),
          prefixIcon: const Icon(Icons.phone_outlined, size: 18),
          enabled: enabled,
        ).copyWith(
          suffixIcon: enabled
              ? null
              : const Icon(Icons.lock_outline_rounded, size: 18),
        ),
    onChanged: enabled ? onPhoneChanged : null,
  );

  Widget _comingSoonBanner() => Container(
    key: const Key('authPhoneComingSoon'),
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF7ED),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFFFED7AA), width: 2),
      boxShadow: const [BoxShadow(color: Color(0xFFFED7AA), offset: Offset(0, 3))],
    ),
    child: Column(
      children: [
        const Icon(
          Icons.lock_outline_rounded,
          color: AppColors.orange,
          size: 28,
        ),
        const SizedBox(height: 10),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.orange,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              tr('auth.phone_coming_soon').toUpperCase(),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 11,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          tr('auth.phone_coming_soon_hint'),
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.textSecondary,
            height: 1.4,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 12),
        TextButton(
          key: const Key('authUseEmailInstead'),
          onPressed: () => onChannelChanged(AuthIdentifierChannel.email),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primary,
            textStyle: const TextStyle(fontWeight: FontWeight.w800),
          ),
          child: Text(tr('auth.use_email_instead')),
        ),
      ],
    ),
  );

  Widget _phoneSection(BuildContext context) {
    final stackVertically = MediaQuery.sizeOf(context).width < 400;
    final fields = stackVertically
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _countryPicker(enabled: _phoneEnabled),
              const SizedBox(height: 8),
              _phoneField(enabled: _phoneEnabled),
            ],
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _countryPicker(enabled: _phoneEnabled),
              const SizedBox(width: 8),
              Expanded(child: _phoneField(enabled: _phoneEnabled)),
            ],
          );

    if (_phoneEnabled) return fields;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [_comingSoonBanner(), const SizedBox(height: 14), fields],
    );
  }

  Widget _emailSection() {
    final showInvalid =
        emailController.text.trim().isNotEmpty && !hasValidEmail;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          key: const Key('authIdentifierEmailField'),
          controller: emailController,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.email],
          autocorrect: false,
          decoration: _fieldDecoration(
            hintText: tr('auth.email_hint'),
            prefixIcon: const Icon(Icons.mail_outline_rounded, size: 18),
          ),
          onChanged: onEmailChanged,
        ),
        if (showInvalid) ...[
          const SizedBox(height: 8),
          Text(
            tr('auth.email_invalid'),
            style: TextStyle(color: Colors.red.shade600, fontSize: 12),
          ),
        ],
        if (isReviewerEmailEntered) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFBFDBFE), width: 2),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline,
                  size: 18,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    tr(
                      'auth.reviewer_detected',
                      namedArgs: {'otp': reviewerFixedOtp},
                    ),
                    style: TextStyle(
                      color: Colors.blueGrey.shade700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _IdentifierTabs(
        channel: channel,
        phoneEnabled: _phoneEnabled,
        onChanged: onChannelChanged,
      ),
      const SizedBox(height: 22),
      AnimatedSize(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          switchInCurve: Curves.easeOut,
          switchOutCurve: Curves.easeIn,
          child: _isEmail
              ? KeyedSubtree(
                  key: const ValueKey(AuthIdentifierChannel.email),
                  child: _emailSection(),
                )
              : KeyedSubtree(
                  key: const ValueKey(AuthIdentifierChannel.phone),
                  child: _phoneSection(context),
                ),
        ),
      ),
    ],
  );
}

class _IdentifierTabs extends StatelessWidget {
  const _IdentifierTabs({
    required this.channel,
    required this.onChanged,
    required this.phoneEnabled,
  });

  final AuthIdentifierChannel channel;
  final ValueChanged<AuthIdentifierChannel> onChanged;
  final bool phoneEnabled;

  @override
  Widget build(BuildContext context) {
    final veryNarrow = MediaQuery.sizeOf(context).width < 380;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5EAF2), width: 2),
        boxShadow: const [BoxShadow(color: Color(0xFFC5D0E0), offset: Offset(0, 3))],
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          children: [
            Expanded(
              child: _IdentifierTab(
                key: const Key('authIdentifierEmailTab'),
                selected: channel == AuthIdentifierChannel.email,
                icon: Icons.mail_outline_rounded,
                label: tr('auth.tab_email'),
                showIcon: !veryNarrow,
                onTap: () => onChanged(AuthIdentifierChannel.email),
              ),
            ),
            Expanded(
              child: _IdentifierTab(
                key: const Key('authIdentifierPhoneTab'),
                selected: channel == AuthIdentifierChannel.phone,
                icon: Icons.phone_outlined,
                label: tr('auth.tab_phone'),
                showIcon: !veryNarrow && phoneEnabled,
                badge: phoneEnabled ? null : tr('auth.tab_soon'),
                onTap: () => onChanged(AuthIdentifierChannel.phone),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IdentifierTab extends StatelessWidget {
  const _IdentifierTab({
    super.key,
    required this.selected,
    required this.icon,
    required this.label,
    required this.showIcon,
    required this.onTap,
    this.badge,
  });

  final bool selected;
  final IconData icon;
  final String label;
  final bool showIcon;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final color = selected ? Colors.white : AppColors.textSecondary;

    return Semantics(
      button: true,
      selected: selected,
      label: badge == null ? label : '$label, $badge',
      child: Material(
        color: selected ? AppColors.primary : Colors.transparent,
        shape: selected
            ? const NeoLedgeBorder(ledgeColor: Color(0xFF0A3A6E), depth: 3)
            : const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (showIcon) ...[
                    Icon(icon, size: 18, color: color),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: color,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      fontSize: 14,
                    ),
                  ),
                  if (badge != null) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.orange,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        badge!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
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
