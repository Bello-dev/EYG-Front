import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:intl_phone_field/countries.dart';
import 'package:mentor_her/core/router/app_router.dart';
import 'package:mentor_her/core/theme/app_colors.dart';
import 'package:mentor_her/features/auth/providers/otp_provider.dart';
import 'package:mentor_her/features/auth/widgets/auth_identifier_form.dart';
import 'package:mentor_her/features/auth/widgets/country_selector_bottom_sheet.dart';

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
      backgroundColor: Colors.transparent,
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

  /// Validate email format
  bool _isValidEmailFormat(String email) {
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );
    return emailRegex.hasMatch(email);
  }

  /// Send OTP for login (same endpoint as registration)
  Future<void> _login() async {
    // Reset OTP state
    ref.read(otpProvider.notifier).reset();

    if (_hasEmailInput) {
      ref
          .read(otpProvider.notifier)
          .setEmail(_emailController.text.trim().toLowerCase());
    } else {
      ref.read(otpProvider.notifier).setPhoneNumber(_fullPhoneNumber);
    }

    // Call the real API
    final success = await ref.read(otpProvider.notifier).sendOtp();

    if (!mounted) return;

    if (success) {
      // Navigate to OTP verification screen
      context.push(RoutePaths.verifyPhone);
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

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () {
            ref.read(otpProvider.notifier).reset();
            context.go(RoutePaths.onboarding);
          },
        ),
      ),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppColors.background,
              AppColors.surfaceTint,
              AppColors.backgroundWarm,
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              children: [
                const SizedBox(height: 16),
                // Logo/Icon
                Container(
                  width: 80,
                  height: 80,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.12),
                    ),
                  ),
                  child: SvgPicture.asset(
                    'assets/images/mentor_her_logo.svg',
                    colorFilter: const ColorFilter.mode(
                      AppColors.primary,
                      BlendMode.srcIn,
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                Text(
                  'Welcome Back',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Start with your email. Use phone only if you do not have email access.',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),

                const SizedBox(height: 48),
                const SizedBox(height: 8),

                // Form Container
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.08),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.07),
                        blurRadius: 28,
                        offset: const Offset(0, 14),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AuthIdentifierForm(
                        emailController: _emailController,
                        phoneController: _phoneController,
                        selectedCountry: _selectedCountry,
                        onOpenCountryPicker: _openCountryPicker,
                        onEmailChanged: (val) {
                          setState(() {
                            final trimmed = val.trim();
                            _isValidEmail =
                                trimmed.isNotEmpty &&
                                _isValidEmailFormat(trimmed);
                          });
                        },
                        onPhoneChanged: (val) {
                          setState(() {
                            _isValidNumber =
                                val.replaceAll(RegExp(r'[^\d]'), '').length >=
                                7;
                          });
                        },
                        hasEmailInput: _hasEmailInput,
                        hasValidEmail: _hasValidEmail,
                        isReviewerEmailEntered: _isReviewerEmailEntered,
                        reviewerFixedOtp: kReviewerFixedOtp,
                        noEmailFallbackText:
                            'No email access? Enter your phone number to receive SMS OTP.',
                        phoneRequiredHintText:
                            'Email is empty, so a valid phone number is required.',
                        fieldRadius: 8,
                      ),

                      // Error message
                      if (otpState.errorMessage != null) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: AppColors.error.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.error_outline,
                                color: AppColors.error,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  otpState.errorMessage!,
                                  style: const TextStyle(
                                    color: AppColors.error,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 24),

                      // Login Button — sends OTP
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _canSendCode && !otpState.isLoading
                              ? _login
                              : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                            elevation: 0,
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
                              : const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text('Send Code'),
                                    SizedBox(width: 8),
                                    Icon(Icons.arrow_forward),
                                  ],
                                ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 32),

                // Sign Up Link
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "Don't have an account?",
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                    TextButton(
                      onPressed: () => context.go(RoutePaths.register),
                      child: const Text(
                        'Sign up',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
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
