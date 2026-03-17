import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/utils/otp_validators.dart';

void main() {
  group('OtpValidators', () {
    // ============================================
    // PHONE VALIDATION
    // ============================================
    group('phone', () {
      test('returns error when null', () {
        expect(OtpValidators.phone(null), isNotNull);
      });

      test('returns error when empty', () {
        expect(OtpValidators.phone(''), isNotNull);
      });

      test('returns error when too short', () {
        expect(OtpValidators.phone('12345'), isNotNull);
      });

      test('returns error when too long', () {
        expect(OtpValidators.phone('1234567890123456'), isNotNull);
      });

      test('returns error for non-digit characters', () {
        expect(OtpValidators.phone('abcdefghij'), isNotNull);
      });

      test('returns null for valid phone (cleaned)', () {
        expect(OtpValidators.phone('123456789'), isNull);
      });

      test('handles phone with spaces and dashes', () {
        // +1-234-567-8901 -> cleaned: 12345678901 (11 digits) -> valid
        expect(OtpValidators.phone('+1-234-567-8901'), isNull);
      });
    });

    // ============================================
    // OTP VALIDATION
    // ============================================
    group('otp', () {
      test('returns error when null', () {
        expect(OtpValidators.otp(null), isNotNull);
      });

      test('returns error when empty', () {
        expect(OtpValidators.otp(''), isNotNull);
      });

      test('returns error when wrong length', () {
        expect(OtpValidators.otp('12345'), isNotNull);
      });

      test('returns error for non-digit OTP', () {
        expect(OtpValidators.otp('abcdef'), isNotNull);
      });

      test('returns null for valid 6-digit OTP', () {
        expect(OtpValidators.otp('123456'), isNull);
      });

      test('supports custom length', () {
        expect(OtpValidators.otp('1234', length: 4), isNull);
        expect(OtpValidators.otp('12345', length: 4), isNotNull);
      });
    });

    // ============================================
    // OTP4 / OTP6 SHORTCUTS
    // ============================================
    group('otp4', () {
      test('validates 4-digit OTP', () {
        expect(OtpValidators.otp4('1234'), isNull);
        expect(OtpValidators.otp4('123456'), isNotNull);
      });
    });

    group('otp6', () {
      test('validates 6-digit OTP', () {
        expect(OtpValidators.otp6('123456'), isNull);
        expect(OtpValidators.otp6('1234'), isNotNull);
      });
    });
  });

  // ============================================
  // PHONE EXTENSION
  // ============================================
  group('PhoneValidators extension', () {
    test('isValidPhone returns true for valid number', () {
      expect('+1234567890'.isValidPhone, isTrue);
    });

    test('isValidPhone returns false for short number', () {
      expect('123'.isValidPhone, isFalse);
    });

    test('isValidPhone returns true for number with dashes', () {
      expect('+1-234-567-8901'.isValidPhone, isTrue);
    });
  });
}
