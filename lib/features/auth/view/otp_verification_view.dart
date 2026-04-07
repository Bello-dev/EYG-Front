import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mentor_her/core/di/service_locator.dart';
import 'package:mentor_her/core/router/app_router.dart';
import 'package:mentor_her/features/auth/providers/otp_provider.dart';

/// OTP Verification View
///
/// Allows users to verify their phone number using a 6-digit code.
/// Calls POST /auth/verify-otp/ then routes based on isNewUser.
class OTPVerificationView extends ConsumerStatefulWidget {
  const OTPVerificationView({super.key});

  @override
  ConsumerState<OTPVerificationView> createState() =>
      _OTPVerificationViewState();
}

class _OTPVerificationViewState extends ConsumerState<OTPVerificationView> {
  @override
  void initState() {
    super.initState();
    // The resend countdown is already running from OtpNotifier.sendOtp()
  }

  void _onKeyTap(String value) {
    final currentOtp = ref.read(otpProvider).otpCode;
    if (currentOtp.length < 6) {
      ref.read(otpProvider.notifier).setOtpCode(currentOtp + value);
    }
  }

  void _onBackspace() {
    final currentOtp = ref.read(otpProvider).otpCode;
    if (currentOtp.isNotEmpty) {
      ref
          .read(otpProvider.notifier)
          .setOtpCode(currentOtp.substring(0, currentOtp.length - 1));
    }
  }

  /// Verify OTP via the real backend
  Future<void> _verifyOtp() async {
    final success = await ref.read(otpProvider.notifier).verifyOtp();

    if (!mounted) return;

    if (success) {
      final otpState = ref.read(otpProvider);

      if (otpState.isNewUser) {
        // New user — needs profile setup
        ref.read(authStateProvider.notifier).setNeedsProfileSetup();
        context.go(RoutePaths.profile);
      } else {
        // Existing user — go to home
        ref.read(authStateProvider.notifier).setAuthenticated();
        context.go(RoutePaths.home);
      }
    }
    // Error is shown from otpState.errorMessage via the UI
  }

  /// Resend OTP via the real backend
  Future<void> _resendOtp() async {
    await ref.read(otpProvider.notifier).resendOtp();
  }

  @override
  Widget build(BuildContext context) {
    final otpState = ref.watch(otpProvider);
    final otpCode = otpState.otpCode;
    final isEmailChannel = otpState.channel == AuthChannel.email;
    final identifierDisplay = otpState.identifier.isNotEmpty
        ? otpState.identifier
        : '+237 XXX XXX XXX';
    final subtitlePrefixKey = isEmailChannel
        ? 'otp_verification.subtitle_prefix_email'
        : 'otp_verification.subtitle_prefix_phone';
    final channelHintKey = isEmailChannel
        ? 'otp_verification.channel_hint_email'
        : 'otp_verification.channel_hint_phone';

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            ref.read(otpProvider.notifier).clearOtpCode();
            context.pop();
          },
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 4),
                Container(
                  width: 24,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFF2CB5EA),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 4),
                Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ],
            ),
          ),
        ],
        elevation: 0,
        backgroundColor: Colors.transparent,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 16),
                    Text(
                      tr(
                        isEmailChannel
                            ? 'otp_verification.title_email'
                            : 'otp_verification.title_phone',
                      ),
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                    ),
                    const SizedBox(height: 12),
                    // Show the current auth identifier (phone or email)
                    RichText(
                      text: TextSpan(
                        text: tr(subtitlePrefixKey),
                        style: Theme.of(
                          context,
                        ).textTheme.bodyLarge?.copyWith(color: Colors.blueGrey),
                        children: [
                          TextSpan(
                            text: identifierDisplay,
                            style: Theme.of(context).textTheme.bodyLarge
                                ?.copyWith(
                                  color: Colors.black,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 40),

                    // 6-digit OTP Input Fields
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(6, (index) {
                        final active = index == otpCode.length;
                        final filled = index < otpCode.length;
                        final char = filled ? otpCode[index] : '';

                        return Container(
                          width: 48,
                          height: 56,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: active || filled
                                  ? const Color(0xFF2CB5EA)
                                  : Colors.grey.shade300,
                              width: active ? 2 : 1,
                            ),
                            borderRadius: BorderRadius.circular(12),
                            color: Colors.white,
                          ),
                          child: Text(
                            char,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        );
                      }),
                    ),

                    const SizedBox(height: 24),

                    // Error message
                    if (otpState.errorMessage != null)
                      Container(
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.red.shade200),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.error_outline,
                              color: Colors.red.shade700,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                otpState.errorMessage!,
                                style: TextStyle(color: Colors.red.shade700),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Resend Timer (real countdown from OtpNotifier)
                    Center(
                      child: otpState.canResend
                          ? TextButton(
                              onPressed: _resendOtp,
                              child: Text(
                                tr('otp_verification.resend'),
                                style: const TextStyle(
                                  color: Color(0xFF2CB5EA),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            )
                          : RichText(
                              text: TextSpan(
                                text: tr('otp_verification.resend_prefix'),
                                style: const TextStyle(color: Colors.blueGrey),
                                children: [
                                  TextSpan(
                                    text: tr(
                                      'otp_verification.resend_timer',
                                      namedArgs: {
                                        'seconds': otpState.resendCountdown
                                            .toString(),
                                      },
                                    ),
                                    style: const TextStyle(
                                      color: Color(0xFF2CB5EA),
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ),
                    const SizedBox(height: 12),

                    // Alternative auth option
                    Center(
                      child: TextButton(
                        onPressed: () => context.pop(),
                        child: Text(
                          tr(channelHintKey),
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 12,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Numeric Keyboard
            Container(
              color: Colors.white,
              child: Column(
                children: [
                  for (var row in [
                    ['1', '2', '3'],
                    ['4', '5', '6'],
                    ['7', '8', '9'],
                  ])
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: row.map((key) {
                        return Expanded(
                          child: InkWell(
                            onTap: () => _onKeyTap(key),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 20),
                              child: Text(
                                key,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  // Last row: empty, 0, backspace
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      const Expanded(child: SizedBox()),
                      Expanded(
                        child: InkWell(
                          onTap: () => _onKeyTap('0'),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(vertical: 20),
                            child: Text(
                              '0',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: InkWell(
                          onTap: _onBackspace,
                          child: const Padding(
                            padding: EdgeInsets.symmetric(vertical: 20),
                            child: Icon(Icons.backspace_outlined),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Verify Button — calls real API
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24.0,
                      vertical: 16,
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: otpState.isOtpComplete && !otpState.isLoading
                            ? _verifyOtp
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2CB5EA),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                          elevation: 0,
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
                            : Text(tr('otp_verification.verify')),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
