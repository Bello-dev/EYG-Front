import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:intl_phone_field/countries.dart';
import 'package:omundu/core/theme/app_colors.dart';

/// How the user wants to receive their verification code.
enum AuthIdentifierChannel { email, phone }

/// Shared contact form for login and registration.
///
/// One method at a time: email (default) or phone, switched with tabs.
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

  InputDecoration _fieldDecoration({
    required String hintText,
    required Widget prefixIcon,
  }) => InputDecoration(
    hintText: hintText,
    prefixIcon: prefixIcon,
    filled: true,
    fillColor: fieldFillColor,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(fieldRadius),
      borderSide: BorderSide(color: Colors.grey.shade300),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(fieldRadius),
      borderSide: BorderSide(color: Colors.grey.shade300),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(fieldRadius),
      borderSide: const BorderSide(color: AppColors.primary, width: 2),
    ),
  );

  Widget _countryPicker() => InkWell(
    onTap: onOpenCountryPicker,
    borderRadius: BorderRadius.circular(fieldRadius),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: fieldFillColor,
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(fieldRadius),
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
  );

  Widget _phoneField() => TextField(
    key: const Key('authIdentifierPhoneField'),
    controller: phoneController,
    keyboardType: TextInputType.phone,
    textInputAction: TextInputAction.done,
    autofillHints: const [AutofillHints.telephoneNumber],
    decoration: _fieldDecoration(
      hintText: tr('auth.phone_hint'),
      prefixIcon: const Icon(Icons.phone_outlined, size: 18),
    ),
    onChanged: onPhoneChanged,
  );

  Widget _phoneSection(BuildContext context) {
    final stackVertically = MediaQuery.sizeOf(context).width < 400;

    if (stackVertically) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [_countryPicker(), const SizedBox(height: 8), _phoneField()],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _countryPicker(),
        const SizedBox(width: 8),
        Expanded(child: _phoneField()),
      ],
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
              color: Colors.lightBlue.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.lightBlue.shade100),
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
      _IdentifierTabs(channel: channel, onChanged: onChannelChanged),
      const SizedBox(height: 18),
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
  const _IdentifierTabs({required this.channel, required this.onChanged});

  final AuthIdentifierChannel channel;
  final ValueChanged<AuthIdentifierChannel> onChanged;

  @override
  Widget build(BuildContext context) {
    final veryNarrow = MediaQuery.sizeOf(context).width < 340;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(16),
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
                showIcon: !veryNarrow,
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
  });

  final bool selected;
  final IconData icon;
  final String label;
  final bool showIcon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.textSecondary;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: selected ? AppColors.surface : Colors.transparent,
        elevation: selected ? 1 : 0,
        shadowColor: AppColors.softShadow,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (showIcon) ...[
                  Icon(icon, size: 18, color: color),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: color,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      fontSize: 14,
                    ),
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
