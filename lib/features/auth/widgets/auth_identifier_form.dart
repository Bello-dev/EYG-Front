import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:intl_phone_field/countries.dart';
import 'package:mentor_her/core/layout/responsive.dart';

/// Shared contact form for auth flows.
///
/// Email is primary. Phone is optional fallback when email is not available.
class AuthIdentifierForm extends StatelessWidget {
  const AuthIdentifierForm({
    super.key,
    required this.emailController,
    required this.phoneController,
    required this.selectedCountry,
    required this.onOpenCountryPicker,
    required this.onEmailChanged,
    required this.onPhoneChanged,
    required this.hasEmailInput,
    required this.hasValidEmail,
    required this.isReviewerEmailEntered,
    required this.reviewerFixedOtp,
    required this.noEmailFallbackText,
    required this.phoneRequiredHintText,
    this.fieldRadius = 10,
    this.fieldFillColor = Colors.white,
  });
  final TextEditingController emailController;
  final TextEditingController phoneController;
  final Country selectedCountry;
  final VoidCallback onOpenCountryPicker;
  final ValueChanged<String> onEmailChanged;
  final ValueChanged<String> onPhoneChanged;
  final bool hasEmailInput;
  final bool hasValidEmail;
  final bool isReviewerEmailEntered;
  final String reviewerFixedOtp;
  final String noEmailFallbackText;
  final String phoneRequiredHintText;
  final double fieldRadius;
  final Color fieldFillColor;

  Widget _fieldLabel(
    BuildContext context,
    String text, {
    TextStyle? style,
    TextAlign textAlign = TextAlign.start,
  }) => Text(text, textAlign: textAlign, softWrap: true, style: style);

  Widget _countryPicker(BuildContext context) => InkWell(
    onTap: onOpenCountryPicker,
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
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(width: 4),
          const Icon(
            Icons.keyboard_arrow_down,
            size: 18,
            color: Colors.blueGrey,
          ),
        ],
      ),
    ),
  );

  Widget _phoneField(BuildContext context) => TextField(
    controller: phoneController,
    keyboardType: TextInputType.phone,
    decoration: InputDecoration(
      hintText: tr('auth.phone_hint'),
      prefixIcon: const Icon(Icons.phone_in_talk_outlined, size: 18),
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
        borderSide: const BorderSide(color: Color(0xFF2CB5EA), width: 2),
      ),
    ),
    onChanged: onPhoneChanged,
  );

  Widget _phoneSection(BuildContext context) {
    final stackVertically = context.screenWidth < 400;

    if (stackVertically) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _countryPicker(context),
          const SizedBox(height: 8),
          _phoneField(context),
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _countryPicker(context),
        const SizedBox(width: 8),
        Expanded(child: _phoneField(context)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _fieldLabel(
        context,
        tr('auth.email_recommended'),
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.bold,
          fontSize: context.screenWidth < 380 ? 13 : null,
        ),
      ),
      const SizedBox(height: 8),
      TextField(
        controller: emailController,
        keyboardType: TextInputType.emailAddress,
        decoration: InputDecoration(
          hintText: tr('auth.email_hint'),
          prefixIcon: const Icon(Icons.email_outlined, size: 18),
          filled: true,
          fillColor: fieldFillColor,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 14,
          ),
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
            borderSide: const BorderSide(color: Color(0xFF2CB5EA), width: 2),
          ),
        ),
        onChanged: onEmailChanged,
      ),
      if (hasEmailInput && !hasValidEmail) ...[
        const SizedBox(height: 8),
        Text(
          tr('auth.email_invalid'),
          style: TextStyle(color: Colors.red.shade600, fontSize: 12),
        ),
      ],
      const SizedBox(height: 14),
      Text(
        tr('auth.email_verification_hint'),
        style: TextStyle(
          color: Colors.blueGrey.shade500,
          fontSize: context.screenWidth < 380 ? 12 : 13,
          height: 1.3,
        ),
      ),
      if (isReviewerEmailEntered) ...[
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.lightBlue.shade50,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.lightBlue.shade100),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.info_outline,
                size: 18,
                color: Color(0xFF2CB5EA),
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
      const SizedBox(height: 22),
      Center(
        child: Text(
          noEmailFallbackText,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.blueGrey.shade500,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      const SizedBox(height: 18),
      _fieldLabel(
        context,
        tr('auth.phone_optional'),
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.bold,
          fontSize: context.screenWidth < 380 ? 13 : null,
        ),
      ),
      const SizedBox(height: 8),
      _phoneSection(context),
      if (!hasEmailInput) ...[
        const SizedBox(height: 14),
        Text(
          phoneRequiredHintText,
          style: TextStyle(
            color: Colors.blueGrey.shade500,
            fontSize: context.screenWidth < 380 ? 12 : 13,
            height: 1.3,
          ),
        ),
      ],
    ],
  );
}
