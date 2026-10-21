import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:omundu/core/di/service_locator.dart';
import 'package:omundu/core/layout/responsive.dart';
import 'package:omundu/core/router/app_router.dart';
import 'package:omundu/core/theme/app_colors.dart';
import 'package:omundu/core/widgets/auth_page_shell.dart';
import 'package:omundu/features/auth/providers/otp_provider.dart';
import '../../../core/neo/neo_shapes.dart';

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

  Future<void> _verifyOtp() async {
    final success = await ref.read(otpProvider.notifier).verifyOtp();

    if (!mounted) return;

    if (success) {
      await ref.read(storageServiceProvider).setOnboardingComplete();
      if (!mounted) return;

      final otpState = ref.read(otpProvider);
      final profileComplete = otpState.user?.profileComplete ?? false;

      if (otpState.user?.passwordIsSet == false) {
        ref.read(authStateProvider.notifier).setNeedsProfileSetup();
        context.go(RoutePaths.setPassword);
      } else if (otpState.isNewUser || !profileComplete) {
        ref.read(authStateProvider.notifier).setNeedsProfileSetup();
        context.go(RoutePaths.profile);
      } else {
        ref.read(authStateProvider.notifier).setAuthenticated();
        context.go(RoutePaths.home);
      }
    }
  }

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
    final compactVertical = context.isCompactHeight;
    final keyVerticalPadding = compactVertical ? 6.0 : 14.0;
    final keyFontSize = context.responsiveValue(compact: 22.0, medium: 24.0);

    return AuthPageShell(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () {
            ref.read(otpProvider.notifier).clearOtpCode();
            context.pop();
          },
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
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
                    color: AppColors.primary,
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
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final horizontal = context.pageHorizontalPadding;
          final bottomPadding = MediaQuery.paddingOf(context).bottom;

          return SizedBox(
            height: constraints.maxHeight,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: horizontal),
                    child: Align(
                      alignment: compactVertical
                          ? Alignment.center
                          : const Alignment(0, 0.35),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            tr(
                              isEmailChannel
                                  ? 'otp_verification.title_email'
                                  : 'otp_verification.title_phone',
                            ),
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                  fontSize: compactVertical ? 24 : null,
                                ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          SizedBox(height: compactVertical ? 6 : 12),
                          RichText(
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            text: TextSpan(
                              text: tr(subtitlePrefixKey),
                              style: Theme.of(context).textTheme.bodyLarge
                                  ?.copyWith(color: AppColors.textSecondary),
                              children: [
                                TextSpan(
                                  text: identifierDisplay,
                                  style: Theme.of(context).textTheme.bodyLarge
                                      ?.copyWith(
                                        color: AppColors.textPrimary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: compactVertical ? 10 : 24),
                          _OtpDigitRow(otpCode: otpCode),
                          SizedBox(height: compactVertical ? 8 : 14),
                          if (otpState.errorMessage != null)
                            Container(
                              padding: const EdgeInsets.all(12),
                              margin: const EdgeInsets.only(bottom: 10),
                              decoration: BoxDecoration(
                                color: AppColors.error.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(8),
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
                                      style: const TextStyle(
                                        color: AppColors.error,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          Center(
                            child: otpState.canResend
                                ? TextButton(
                                    onPressed: _resendOtp,
                                    child: Text(
                                      tr('otp_verification.resend'),
                                      style: const TextStyle(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  )
                                : RichText(
                                    textAlign: TextAlign.center,
                                    text: TextSpan(
                                      text: tr(
                                        'otp_verification.resend_prefix',
                                      ),
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                      ),
                                      children: [
                                        TextSpan(
                                          text: tr(
                                            'otp_verification.resend_timer',
                                            namedArgs: {
                                              'seconds': otpState
                                                  .resendCountdown
                                                  .toString(),
                                            },
                                          ),
                                          style: const TextStyle(
                                            color: AppColors.primary,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                          ),
                          SizedBox(height: compactVertical ? 0 : 4),
                          Center(
                            child: TextButton(
                              onPressed: () => context.pop(),
                              child: Text(
                                tr(channelHintKey),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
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
                ),
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.fromLTRB(
                    horizontal,
                    compactVertical ? 4 : 10,
                    horizontal,
                    bottomPadding + (compactVertical ? 4 : 8),
                  ),
                  color: AppColors.surface,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final row in [
                        ['1', '2', '3'],
                        ['4', '5', '6'],
                        ['7', '8', '9'],
                      ])
                        Row(
                          children: row
                              .map(
                                (key) => Expanded(
                                  child: InkWell(
                                    onTap: () => _onKeyTap(key),
                                    borderRadius: BorderRadius.circular(12),
                                    child: Padding(
                                      padding: EdgeInsets.symmetric(
                                        vertical: keyVerticalPadding,
                                      ),
                                      child: Text(
                                        key,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: keyFontSize,
                                          fontWeight: FontWeight.w400,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      Row(
                        children: [
                          const Expanded(child: SizedBox()),
                          Expanded(
                            child: InkWell(
                              onTap: () => _onKeyTap('0'),
                              borderRadius: BorderRadius.circular(12),
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                  vertical: keyVerticalPadding,
                                ),
                                child: Text(
                                  '0',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: keyFontSize,
                                    fontWeight: FontWeight.w400,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: InkWell(
                              onTap: _onBackspace,
                              borderRadius: BorderRadius.circular(12),
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                  vertical: keyVerticalPadding,
                                ),
                                child: const Icon(
                                  Icons.backspace_outlined,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          0,
                          compactVertical ? 6 : 12,
                          0,
                          0,
                        ),
                        child: SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed:
                                otpState.isOtpComplete && !otpState.isLoading
                                ? _verifyOtp
                                : null,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              padding: EdgeInsets.symmetric(
                                vertical: compactVertical ? 12 : 16,
                              ),
                              shape: const NeoLedgeBorder(
                                ledgeColor: Color(0xFF0A3A6E),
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
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _OtpDigitRow extends StatelessWidget {
  const _OtpDigitRow({required this.otpCode});

  final String otpCode;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const digitCount = 6;
      final gap = context.responsiveValue(compact: 5.0, medium: 8.0);
      final availableWidth = constraints.maxWidth.isFinite
          ? constraints.maxWidth
          : MediaQuery.sizeOf(context).width;
      final totalGap = gap * (digitCount - 1);
      final cellWidth = ((availableWidth - totalGap) / digitCount).clamp(
        28.0,
        56.0,
      );
      final cellHeight = (cellWidth * 1.12).clamp(44.0, 60.0);
      final fontSize = (cellWidth * 0.45).clamp(18.0, 26.0);

      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(digitCount, (index) {
          final active = index == otpCode.length;
          final filled = index < otpCode.length;
          final char = filled ? otpCode[index] : '';

          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                right: index == digitCount - 1 ? 0 : gap,
              ),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                height: cellHeight,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: active || filled
                        ? AppColors.primary
                        : Colors.grey.shade300,
                    width: active ? 2 : 1,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  color: AppColors.surface,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    char,
                    style: TextStyle(
                      fontSize: fontSize,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      );
    },
  );
}
