import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl_phone_field/countries.dart';
import 'package:mentor_her/core/router/app_router.dart';
import 'package:mentor_her/core/theme/app_colors.dart';
import 'package:mentor_her/features/auth/providers/otp_provider.dart';
import 'package:mentor_her/features/auth/widgets/auth_identifier_form.dart';
import 'package:mentor_her/features/auth/widgets/country_selector_bottom_sheet.dart';
import 'package:mentor_her/features/auth/widgets/responsive_auth_scaffold.dart';

/// Registration View (Phone Number Entry)
///
/// "Let's get started" screen.
/// Calls POST /auth/send-otp/ then navigates to OTP verification.
class RegistrationView extends ConsumerStatefulWidget {
  const RegistrationView({super.key});

  @override
  ConsumerState<RegistrationView> createState() => _RegistrationViewState();
}

class _RegistrationViewState extends ConsumerState<RegistrationView> {
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  late Country _selectedCountry;
  bool _isValidNumber = false;
  bool _isValidEmail = false;

  bool get _hasEmailInput => _emailController.text.trim().isNotEmpty;
  bool get _hasValidEmail => _isValidEmail;
  bool get _hasValidPhone => _isValidNumber;
  bool get _canSendCode => _hasEmailInput ? _hasValidEmail : _hasValidPhone;

  bool get _isReviewerEmailEntered =>
      _emailController.text.trim().toLowerCase() == kReviewerTestEmail;

  @override
  void initState() {
    super.initState();
    _selectedCountry = countries.firstWhere(
      (country) => country.code == 'CM',
      orElse: () => countries.first,
    );
  }

  void _openCountryPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width,
        maxHeight: MediaQuery.sizeOf(context).height,
      ),
      builder: (context) => CountrySelectorBottomSheet(
        selectedCountry: _selectedCountry,
        onCountrySelected: (Country country) {
          if (mounted) {
            setState(() {
              _selectedCountry = country;
            });
          }
        },
      ),
    );
  }

  String get _fullPhoneNumber {
    final digits = _phoneController.text.replaceAll(RegExp(r'[^\d]'), '');
    return '+${_selectedCountry.dialCode}$digits';
  }

  Future<void> _sendCode() async {
    ref.read(otpProvider.notifier).reset();

    if (_hasEmailInput) {
      ref
          .read(otpProvider.notifier)
          .setEmail(_emailController.text.trim().toLowerCase());
    } else {
      ref.read(otpProvider.notifier).setPhoneNumber(_fullPhoneNumber);
    }

    final success = await ref.read(otpProvider.notifier).sendOtp();

    if (!mounted) return;

    if (success) {
      unawaited(context.push(RoutePaths.verifyPhone));
    } else {
      final error = ref.read(otpProvider).errorMessage;
      if (error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error), backgroundColor: AppColors.error),
        );
      }
    }
  }

  bool _isValidEmailFormat(String email) {
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );
    return emailRegex.hasMatch(email);
  }

  @override
  Widget build(BuildContext context) {
    final otpState = ref.watch(otpProvider);
    return ResponsiveAuthScaffold(
      title: tr('registration.title'),
      subtitle: tr('registration.subtitle'),
      showProgressDots: true,
      errorMessage: otpState.errorMessage,
      info: tr('registration.info'),
      footerText: tr('registration.have_account'),
      footerActionText: tr('registration.log_in'),
      footerRoute: RoutePaths.login,
      form: AuthIdentifierForm(
        emailController: _emailController,
        phoneController: _phoneController,
        selectedCountry: _selectedCountry,
        onOpenCountryPicker: _openCountryPicker,
        onEmailChanged: (val) {
          setState(() {
            final trimmed = val.trim();
            _isValidEmail = trimmed.isNotEmpty && _isValidEmailFormat(trimmed);
          });
        },
        onPhoneChanged: (val) {
          setState(() {
            _isValidNumber = val.replaceAll(RegExp(r'[^\d]'), '').length >= 8;
          });
        },
        hasEmailInput: _hasEmailInput,
        hasValidEmail: _hasValidEmail,
        isReviewerEmailEntered: _isReviewerEmailEntered,
        reviewerFixedOtp: kReviewerFixedOtp,
        noEmailFallbackText: tr('registration.no_email_fallback'),
        phoneRequiredHintText: tr('login.phone_required_hint'),
        fieldRadius: 18,
        fieldFillColor: AppColors.surfaceVariant,
      ),
      primaryAction: _AuthPrimaryButton(
        label: tr('registration.send_code'),
        loading: otpState.isLoading,
        enabled: _canSendCode,
        onPressed: _sendCode,
      ),
    );
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }
}

class _AuthPrimaryButton extends StatelessWidget {
  const _AuthPrimaryButton({
    required this.label,
    required this.loading,
    required this.enabled,
    required this.onPressed,
  });

  final String label;
  final bool loading;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: ElevatedButton(
      onPressed: enabled && !loading ? onPressed : null,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        elevation: 0,
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
      child: loading
          ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
    ),
  );
}
