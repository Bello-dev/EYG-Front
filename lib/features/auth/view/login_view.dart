import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl_phone_field/countries.dart';
import 'package:omundu/core/di/current_user_provider.dart';
import 'package:omundu/core/di/service_locator.dart';
import 'package:omundu/core/network/api_exceptions.dart';
import 'package:omundu/core/router/app_router.dart';
import 'package:omundu/core/theme/app_colors.dart';
import 'package:omundu/features/auth/providers/otp_provider.dart';
import 'package:omundu/features/auth/widgets/auth_identifier_form.dart';
import 'package:omundu/features/auth/widgets/country_selector_bottom_sheet.dart';
import 'package:omundu/features/auth/widgets/responsive_auth_scaffold.dart';

// Login uses OTP flow (backend has no passwords)

/// Login View
///
/// "Welcome Back" screen for existing users.
/// OTP-based login (same flow as registration — backend has no passwords).
class LoginView extends ConsumerStatefulWidget {
  const LoginView({super.key});

  @override
  ConsumerState<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends ConsumerState<LoginView> {
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  late Country _selectedCountry;
  bool _isValidEmail = false;
  AuthIdentifierChannel _channel = AuthIdentifierChannel.email;

  bool get _hasValidEmail => _isValidEmail;
  bool get _useEmail => _channel == AuthIdentifierChannel.email;
  bool get _canSendCode => _useEmail && _hasValidEmail;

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

  bool _isValidEmailFormat(String email) {
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );
    return emailRegex.hasMatch(email);
  }

  Future<void> _login() async {
    final password = _passwordController.text;
    final identifier = _useEmail
        ? _emailController.text.trim().toLowerCase()
        : '+${_selectedCountry.dialCode}${_phoneController.text.replaceAll(RegExp(r'\D'), '')}';
    if (password.length >= 8 && identifier.isNotEmpty) {
      try {
        final result = await ref.read(authRepositoryProvider).loginWithPassword(
          identifier: identifier,
          password: password,
          isEmail: _useEmail,
        );
        if (!mounted) return;
        ref.invalidate(currentUserProvider);
        if (result.user != null && !result.user!.profileComplete) {
          ref.read(authStateProvider.notifier).setNeedsProfileSetup();
          context.go(RoutePaths.profile);
        } else {
          ref.read(authStateProvider.notifier).setAuthenticated();
          context.go(RoutePaths.home);
        }
        return;
      } on ApiException catch (error) {
        if (!mounted) return;
        if (error.message == 'password_not_set') {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('v2.password_missing'.tr())),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(error.message), backgroundColor: AppColors.error),
          );
        }
        return;
      }
    }
  }

  Future<void> _sendCode() async {
    if (!_useEmail) return;

    ref.read(otpProvider.notifier).reset();
    ref
        .read(otpProvider.notifier)
        .setEmail(_emailController.text.trim().toLowerCase());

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

  @override
  Widget build(BuildContext context) {
    final otpState = ref.watch(otpProvider);
    return ResponsiveAuthScaffold(
      title: tr('login.title'),
      subtitle: tr('login.subtitle'),
      centerTitle: true,
      errorMessage: otpState.errorMessage,
      footerText: tr('login.no_account'),
      footerActionText: tr('login.sign_up'),
      footerRoute: RoutePaths.register,
      privacyLabel: tr('settings.privacy_policy'),
      termsLabel: tr('settings.terms_of_use'),
      form: AuthIdentifierForm(
        channel: _channel,
        onChannelChanged: (channel) {
          setState(() => _channel = channel);
        },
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
        onPhoneChanged: (_) {},
        hasValidEmail: _hasValidEmail,
        isReviewerEmailEntered: _isReviewerEmailEntered,
        reviewerFixedOtp: kReviewerFixedOtp,
        fieldRadius: 18,
        fieldFillColor: AppColors.surfaceVariant,
      ),
      primaryAction: Column(
        children: [
          TextField(
            controller: _passwordController,
            obscureText: true,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'v2.password'.tr(),
              filled: true,
              fillColor: AppColors.surfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          _AuthPrimaryButton(
            label: 'v2.login_password'.tr(),
            loading: otpState.isLoading,
            enabled: _passwordController.text.length >= 8 && (_canSendCode || _phoneController.text.trim().length >= 6),
            onPressed: _login,
          ),
          TextButton(
            onPressed: _useEmail ? _sendCode : null,
            child: Text('v2.login_otp'.tr()),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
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
  Widget build(BuildContext context) {
    final veryNarrow = MediaQuery.sizeOf(context).width < 340;

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: enabled && !loading ? onPressed : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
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
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (!veryNarrow) ...[
                    const SizedBox(width: 8),
                    const Icon(Icons.arrow_forward_rounded),
                  ],
                ],
              ),
      ),
    );
  }
}
