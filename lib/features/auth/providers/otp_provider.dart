import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/current_user_provider.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/network/api_exceptions.dart';
import '../model/user_model.dart';

/// Google review test credentials (Option 1: fixed OTP account)
const String kReviewerTestEmail = 'reviewer@test.com';
const String kReviewerFixedOtp = '123456';

/// Authentication channel
enum AuthChannel { sms, email }

/// OTP status
enum OtpStatus { initial, sendingOtp, otpSent, verifyingOtp, verified, error }

/// OTP State class
class OtpState {
  const OtpState({
    this.status = OtpStatus.initial,
    this.identifier = '',
    this.channel = AuthChannel.sms,
    this.otpCode = '',
    this.errorMessage,
    this.isLoading = false,
    this.resendCountdown = 0,
    this.isNewUser = false,
    this.user,
  });
  final OtpStatus status;
  final String identifier; // Can be phone number or email
  final AuthChannel channel; // 'sms' or 'email'
  final String otpCode;
  final String? errorMessage;
  final bool isLoading;
  final int resendCountdown;
  final bool isNewUser;
  final UserModel? user;

  bool get canResend => resendCountdown == 0;
  bool get isOtpComplete => otpCode.length == 6;

  OtpState copyWith({
    OtpStatus? status,
    String? identifier,
    AuthChannel? channel,
    String? otpCode,
    String? errorMessage,
    bool? isLoading,
    int? resendCountdown,
    bool? isNewUser,
    UserModel? user,
  }) => OtpState(
    status: status ?? this.status,
    identifier: identifier ?? this.identifier,
    channel: channel ?? this.channel,
    otpCode: otpCode ?? this.otpCode,
    errorMessage: errorMessage,
    isLoading: isLoading ?? this.isLoading,
    resendCountdown: resendCountdown ?? this.resendCountdown,
    isNewUser: isNewUser ?? this.isNewUser,
    user: user ?? this.user,
  );
}

/// OTP Notifier (Riverpod)
class OtpNotifier extends StateNotifier<OtpState> {
  OtpNotifier(this._ref) : super(const OtpState());
  final Ref _ref;
  static const int resendTimeout = 60;

  bool get isReviewerTestAccount =>
      state.channel == AuthChannel.email &&
      state.identifier.trim().toLowerCase() == kReviewerTestEmail;

  String _normalizeIdentifier(String value, AuthChannel channel) {
    final trimmed = value.trim();
    return channel == AuthChannel.email ? trimmed.toLowerCase() : trimmed;
  }

  void setIdentifier(String value, {AuthChannel channel = AuthChannel.sms}) {
    final normalized = _normalizeIdentifier(value, channel);
    state = state.copyWith(identifier: normalized, channel: channel);
  }

  void setPhoneNumber(String value) {
    setIdentifier(value);
  }

  void setEmail(String value) {
    setIdentifier(value, channel: AuthChannel.email);
  }

  void setOtpCode(String value) {
    if (value.length <= 6) {
      state = state.copyWith(otpCode: value);
    }
  }

  void clearOtpCode() {
    state = state.copyWith(otpCode: '');
  }

  /// Send OTP to phone number or email
  Future<bool> sendOtp({AuthChannel? channel}) async {
    final finalChannel = channel ?? state.channel;
    final channelStr = finalChannel == AuthChannel.email ? 'email' : 'sms';
    final normalizedIdentifier = _normalizeIdentifier(
      state.identifier,
      finalChannel,
    );

    if (normalizedIdentifier.isEmpty) {
      final errorMsg = finalChannel == AuthChannel.email
          ? tr('auth.email_required')
          : tr('auth.phone_required');
      state = state.copyWith(errorMessage: errorMsg);
      return false;
    }

    state = state.copyWith(
      isLoading: true,
      status: OtpStatus.sendingOtp,
      channel: finalChannel,
      identifier: normalizedIdentifier,
    );

    if (finalChannel == AuthChannel.email &&
        normalizedIdentifier == kReviewerTestEmail) {
      state = state.copyWith(status: OtpStatus.otpSent, isLoading: false);
      _startResendCountdown();
      return true;
    }

    try {
      final authRepo = _ref.read(authRepositoryProvider);
      await authRepo.sendOtp(normalizedIdentifier, channel: channelStr);

      state = state.copyWith(status: OtpStatus.otpSent, isLoading: false);
      _startResendCountdown();
      return true;
    } on ApiException catch (e) {
      AppLogger.e('Failed to send OTP', e);
      state = state.copyWith(
        errorMessage: e.message,
        status: OtpStatus.error,
        isLoading: false,
      );
      return false;
    } catch (e) {
      AppLogger.e('Unexpected error sending OTP', e);
      state = state.copyWith(
        errorMessage: tr('common.connection_error'),
        status: OtpStatus.error,
        isLoading: false,
      );
      return false;
    }
  }

  /// Verify OTP code
  Future<bool> verifyOtp() async {
    if (state.otpCode.length != 6) {
      state = state.copyWith(
        errorMessage: tr('otp_verification.incomplete_code'),
      );
      return false;
    }

    if (isReviewerTestAccount && state.otpCode != kReviewerFixedOtp) {
      state = state.copyWith(
        errorMessage: tr(
          'otp_verification.reviewer_otp_hint',
          namedArgs: {'otp': kReviewerFixedOtp},
        ),
      );
      return false;
    }

    state = state.copyWith(isLoading: true, status: OtpStatus.verifyingOtp);

    try {
      final authRepo = _ref.read(authRepositoryProvider);
      final result = await authRepo.verifyOtp(
        identifier: state.identifier,
        otpCode: state.otpCode,
        isEmail: state.channel == AuthChannel.email,
      );

      // Confirm the newly issued token against /auth/me/ before routing. A
      // temporary profile-refresh failure must not undo a valid OTP session.
      _ref.invalidate(currentUserProvider);
      try {
        await _ref.read(currentUserProvider.future);
      } catch (error, stackTrace) {
        AppLogger.w(
          'OTP accepted; current-user refresh failed',
          error,
          stackTrace,
        );
        _ref.invalidate(currentUserProvider);
      }

      state = state.copyWith(
        status: OtpStatus.verified,
        isLoading: false,
        isNewUser: result.isNewUser,
        user: result.user,
      );
      return true;
    } on ApiException catch (e) {
      AppLogger.e('Failed to verify OTP', e);
      state = state.copyWith(
        errorMessage: e.message,
        status: OtpStatus.error,
        isLoading: false,
      );
      return false;
    } catch (e) {
      AppLogger.e('Unexpected error verifying OTP', e);
      state = state.copyWith(
        errorMessage: tr('common.connection_error'),
        status: OtpStatus.error,
        isLoading: false,
      );
      return false;
    }
  }

  /// Resend OTP
  Future<bool> resendOtp() async {
    if (!state.canResend) return false;
    state = state.copyWith(otpCode: '');
    return sendOtp();
  }

  void _startResendCountdown() {
    state = state.copyWith(resendCountdown: resendTimeout);
    _tickCountdown();
  }

  Future<void> _tickCountdown() async {
    while (state.resendCountdown > 0 && mounted) {
      await Future.delayed(const Duration(seconds: 1));
      if (mounted) {
        state = state.copyWith(resendCountdown: state.resendCountdown - 1);
      }
    }
  }

  void reset() {
    state = const OtpState();
  }
}

/// OTP provider
final otpProvider = StateNotifierProvider<OtpNotifier, OtpState>(
  OtpNotifier.new,
);
