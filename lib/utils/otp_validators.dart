/// Phone Validator for OTP authentication
///
/// Validates phone numbers for OTP verification.
extension PhoneValidators on String {
  /// Check if this string is a valid phone number
  bool get isValidPhone {
    final phoneRegex = RegExp(r'^\+?[\d\s-]{10,}$');
    return phoneRegex.hasMatch(this);
  }
}

/// OTP Validators
abstract class OtpValidators {
  /// Validate phone number
  static String? phone(String? value) {
    if (value == null || value.isEmpty) {
      return 'Phone number is required';
    }

    // Remove spaces, dashes, and plus sign for validation
    final cleaned = value.replaceAll(RegExp(r'[\s\-\+]'), '');

    if (cleaned.length < 9) {
      return 'Phone number is too short';
    }

    if (cleaned.length > 15) {
      return 'Phone number is too long';
    }

    if (!RegExp(r'^[\d]+$').hasMatch(cleaned)) {
      return 'Phone number must contain only digits';
    }

    return null;
  }

  /// Validate OTP code (typically 4-6 digits)
  static String? otp(String? value, {int length = 6}) {
    if (value == null || value.isEmpty) {
      return 'OTP code is required';
    }

    if (value.length != length) {
      return 'OTP code must be $length digits';
    }

    if (!RegExp(r'^[\d]+$').hasMatch(value)) {
      return 'OTP code must contain only digits';
    }

    return null;
  }

  /// Validate 4-digit OTP
  static String? otp4(String? value) => otp(value, length: 4);

  /// Validate 6-digit OTP
  static String? otp6(String? value) => otp(value);
}
