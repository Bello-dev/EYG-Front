import 'package:flutter/foundation.dart';

/// OTP ViewModel
///
/// Manages phone OTP authentication state and user interactions.
class OtpViewModel extends ChangeNotifier {
  // ============================================
  // STATE
  // ============================================

  OtpState _state = OtpState.initial;
  String _phoneNumber = '';
  String _otpCode = '';
  String? _verificationId;
  String? _errorMessage;
  bool _isLoading = false;
  int _resendCountdown = 0;
  static const int resendTimeout = 60;

  // ============================================
  // GETTERS
  // ============================================

  OtpState get state => _state;
  String get phoneNumber => _phoneNumber;
  String get otpCode => _otpCode;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _isLoading;
  int get resendCountdown => _resendCountdown;
  bool get canResend => _resendCountdown == 0;

  /// Check if OTP code is complete (6 digits)
  bool get isOtpComplete => _otpCode.length == 6;

  // ============================================
  // SETTERS
  // ============================================

  void setPhoneNumber(String value) {
    _phoneNumber = value;
    _errorMessage = null;
    notifyListeners();
  }

  void setOtpCode(String value) {
    if (value.length <= 6) {
      _otpCode = value;
      _errorMessage = null;
      notifyListeners();
    }
  }

  void clearOtpCode() {
    _otpCode = '';
    notifyListeners();
  }

  // ============================================
  // OTP ACTIONS
  // ============================================

  /// Send OTP to phone number
  Future<bool> sendOtp() async {
    if (_phoneNumber.isEmpty) {
      _errorMessage = 'Please enter your phone number';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    _state = OtpState.sendingOtp;
    notifyListeners();

    try {
      // TODO: Implement actual OTP sending via Firebase Auth or SMS service
      await Future.delayed(const Duration(seconds: 2));

      // Simulate receiving verification ID
      _verificationId = 'mock_verification_id';
      _state = OtpState.otpSent;
      _startResendCountdown();

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to send OTP. Please try again.';
      _state = OtpState.error;
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Verify OTP code
  Future<bool> verifyOtp() async {
    if (_otpCode.length != 6) {
      _errorMessage = 'Please enter the complete 6-digit OTP';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    _state = OtpState.verifyingOtp;
    notifyListeners();

    try {
      // TODO: Implement actual OTP verification
      await Future.delayed(const Duration(seconds: 2));

      _state = OtpState.verified;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Invalid OTP. Please try again.';
      _state = OtpState.error;
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Resend OTP
  Future<bool> resendOtp() async {
    if (!canResend) return false;
    
    _otpCode = '';
    return sendOtp();
  }

  // ============================================
  // TIMER
  // ============================================

  void _startResendCountdown() {
    _resendCountdown = resendTimeout;
    _tickCountdown();
  }

  void _tickCountdown() async {
    while (_resendCountdown > 0) {
      await Future.delayed(const Duration(seconds: 1));
      _resendCountdown--;
      notifyListeners();
    }
  }

  // ============================================
  // RESET
  // ============================================

  void reset() {
    _state = OtpState.initial;
    _phoneNumber = '';
    _otpCode = '';
    _verificationId = null;
    _errorMessage = null;
    _isLoading = false;
    _resendCountdown = 0;
    notifyListeners();
  }

  @override
  void dispose() {
    super.dispose();
  }
}

/// OTP authentication state
enum OtpState {
  initial,
  sendingOtp,
  otpSent,
  verifyingOtp,
  verified,
  error,
}
