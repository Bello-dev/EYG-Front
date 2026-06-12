import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl_phone_field/countries.dart';
import 'package:mentor_her/core/layout/responsive.dart';
import 'package:mentor_her/core/router/app_router.dart';
import 'package:mentor_her/core/theme/app_colors.dart';
import 'package:mentor_her/core/widgets/auth_page_shell.dart';
import 'package:mentor_her/features/auth/providers/otp_provider.dart';
import 'package:mentor_her/features/auth/widgets/auth_identifier_form.dart';
import 'package:mentor_her/features/auth/widgets/country_selector_bottom_sheet.dart';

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
    final keyboardOpen = context.viewInsets.bottom > 0;
    final compactVertical = context.isCompactHeight || keyboardOpen;
    final sectionGap = context.responsiveValue(
      compact: compactVertical ? 12.0 : 20.0,
      medium: 28.0,
      expanded: 32.0,
    );

    return AuthPageShell(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () {
            ref.read(otpProvider.notifier).reset();
            context.go(RoutePaths.onboarding);
          },
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Row(
              children: [
                Container(
                  width: 24,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 4),
                Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 4),
                Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: ResponsiveScrollPage(
        padding: EdgeInsets.fromLTRB(
          0,
          compactVertical ? 8 : 16,
          0,
          16 + context.viewInsets.bottom,
        ),
        centerContent: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              tr('registration.title'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
                fontSize: compactVertical ? 24 : null,
              ),
            ),
            SizedBox(height: compactVertical ? 6 : 12),
            Text(
              tr('registration.subtitle'),
              maxLines: compactVertical ? 2 : 4,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary),
            ),
            SizedBox(height: sectionGap),
            AuthFormCard(
              child: AuthIdentifierForm(
                emailController: _emailController,
                phoneController: _phoneController,
                selectedCountry: _selectedCountry,
                onOpenCountryPicker: _openCountryPicker,
                onEmailChanged: (val) {
                  setState(() {
                    final trimmed = val.trim();
                    _isValidEmail =
                        trimmed.isNotEmpty && _isValidEmailFormat(trimmed);
                  });
                },
                onPhoneChanged: (val) {
                  setState(() {
                    _isValidNumber =
                        val.replaceAll(RegExp(r'[^\d]'), '').length >= 8;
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
            ),
            const SizedBox(height: 16),
            if (otpState.errorMessage != null)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.error.withValues(alpha: 0.2),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: AppColors.error,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        otpState.errorMessage!,
                        style: const TextStyle(color: AppColors.error),
                      ),
                    ),
                  ],
                ),
              ),
            Container(
              padding: EdgeInsets.all(compactVertical ? 12 : 16),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.12),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline, color: AppColors.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      tr('registration.info'),
                      maxLines: compactVertical ? 2 : 4,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: sectionGap),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _canSendCode && !otpState.isLoading
                    ? _sendCode
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                child: otpState.isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(tr('registration.send_code')),
              ),
            ),
            const SizedBox(height: 16),
            ResponsiveFooterActions(
              leading: Text(
                tr('registration.have_account'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              action: TextButton(
                onPressed: () => context.go(RoutePaths.login),
                child: Text(
                  tr('registration.log_in'),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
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
