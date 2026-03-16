import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/service_locator.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/network/api_exceptions.dart';
import '../model/user_model.dart';

/// OTP state
enum OtpStatus {
  initial,
  sendingOtp,
  otpSent,
  verifyingOtp,
  verified,
  error,
}

/// OTP State class
class OtpState {
  final OtpStatus status;
  final String phoneNumber;
  final String otpCode;
  final String? errorMessage;
  final bool isLoading;
  final int resendCountdown;
  final bool isNewUser;
  final UserModel? user;

  const OtpState({
    this.status = OtpStatus.initial,
    this.phoneNumber = '',
    this.otpCode = '',
    this.errorMessage,
    this.isLoading = false,
    this.resendCountdown = 0,
    this.isNewUser = false,
    this.user,
  });

  bool get canResend => resendCountdown == 0;
  bool get isOtpComplete => otpCode.length == 6;

  OtpState copyWith({
    OtpStatus? status,
    String? phoneNumber,
    String? otpCode,
    String? errorMessage,
    bool? isLoading,
    int? resendCountdown,
    bool? isNewUser,
    UserModel? user,
  }) {
    return OtpState(
      status: status ?? this.status,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      otpCode: otpCode ?? this.otpCode,
      errorMessage: errorMessage,
      isLoading: isLoading ?? this.isLoading,
      resendCountdown: resendCountdown ?? this.resendCountdown,
      isNewUser: isNewUser ?? this.isNewUser,
      user: user ?? this.user,
    );
  }
}

/// OTP Notifier (Riverpod)
class OtpNotifier extends StateNotifier<OtpState> {
  final Ref _ref;
  static const int resendTimeout = 60;

  OtpNotifier(this._ref) : super(const OtpState());

  void setPhoneNumber(String value) {
    state = state.copyWith(phoneNumber: value, errorMessage: null);
  }

  void setOtpCode(String value) {
    if (value.length <= 6) {
      state = state.copyWith(otpCode: value, errorMessage: null);
    }
  }

  void clearOtpCode() {
    state = state.copyWith(otpCode: '');
  }

  /// Send OTP to phone number
  Future<bool> sendOtp() async {
    if (state.phoneNumber.isEmpty) {
      state = state.copyWith(errorMessage: 'Please enter your phone number');
      return false;
    }

    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
      status: OtpStatus.sendingOtp,
    );

    try {
      final authRepo = _ref.read(authRepositoryProvider);
      await authRepo.sendOtp(state.phoneNumber, channel: 'sms');

      state = state.copyWith(
        status: OtpStatus.otpSent,
        isLoading: false,
      );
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
        errorMessage: 'Connection error. Please check your internet and try again.',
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
        errorMessage: 'Please enter the complete 6-digit OTP',
      );
      return false;
    }

    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
      status: OtpStatus.verifyingOtp,
    );

    try {
      final authRepo = _ref.read(authRepositoryProvider);
      final result = await authRepo.verifyOtp(
        phoneNumber: state.phoneNumber,
        otpCode: state.otpCode,
      );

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
        errorMessage: 'Connection error. Please check your internet and try again.',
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
final otpProvider = StateNotifierProvider<OtpNotifier, OtpState>((ref) {
  return OtpNotifier(ref);
});
