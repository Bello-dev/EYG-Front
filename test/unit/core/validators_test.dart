import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/utils/validators.dart';

void main() {
  group('Validators', () {
    // ============================================
    // EMAIL VALIDATION
    // ============================================
    group('email', () {
      test('returns error when null', () {
        expect(Validators.email(null), isNotNull);
      });

      test('returns error when empty', () {
        expect(Validators.email(''), isNotNull);
      });

      test('returns error for invalid email without @', () {
        expect(Validators.email('invalidemail'), isNotNull);
      });

      test('returns error for invalid email without domain', () {
        expect(Validators.email('test@'), isNotNull);
      });

      test('returns error for invalid email without TLD', () {
        expect(Validators.email('test@domain'), isNotNull);
      });

      test('returns null for valid email', () {
        expect(Validators.email('user@example.com'), isNull);
      });

      test('returns null for valid email with plus', () {
        expect(Validators.email('user+tag@example.com'), isNull);
      });

      test('returns null for valid email with dots', () {
        expect(Validators.email('first.last@example.co.uk'), isNull);
      });
    });

    // ============================================
    // PASSWORD VALIDATION
    // ============================================
    group('password', () {
      test('returns error when null', () {
        expect(Validators.password(null), isNotNull);
      });

      test('returns error when empty', () {
        expect(Validators.password(''), isNotNull);
      });

      test('returns error when too short', () {
        expect(Validators.password('Ab1'), isNotNull);
      });

      test('returns error without uppercase', () {
        expect(Validators.password('abcdefg1'), isNotNull);
      });

      test('returns error without lowercase', () {
        expect(Validators.password('ABCDEFG1'), isNotNull);
      });

      test('returns error without number', () {
        expect(Validators.password('Abcdefgh'), isNotNull);
      });

      test('returns null for valid password', () {
        expect(Validators.password('Abcdefg1'), isNull);
      });

      test('returns null for complex password', () {
        expect(Validators.password('MyP@ssw0rd!'), isNull);
      });
    });

    // ============================================
    // CONFIRM PASSWORD
    // ============================================
    group('confirmPassword', () {
      test('returns error when null', () {
        expect(Validators.confirmPassword(null, 'password'), isNotNull);
      });

      test('returns error when empty', () {
        expect(Validators.confirmPassword('', 'password'), isNotNull);
      });

      test('returns error when passwords do not match', () {
        expect(Validators.confirmPassword('different', 'password'), isNotNull);
      });

      test('returns null when passwords match', () {
        expect(Validators.confirmPassword('password', 'password'), isNull);
      });
    });

    // ============================================
    // REQUIRED FIELD
    // ============================================
    group('required', () {
      test('returns error when null', () {
        expect(Validators.required(null), isNotNull);
      });

      test('returns error when empty', () {
        expect(Validators.required(''), isNotNull);
      });

      test('returns error when only whitespace', () {
        expect(Validators.required('   '), isNotNull);
      });

      test('returns null for non-empty value', () {
        expect(Validators.required('hello'), isNull);
      });

      test('includes field name in error message', () {
        final result = Validators.required(null, 'Name');
        expect(result, contains('Name'));
      });
    });

    // ============================================
    // USERNAME
    // ============================================
    group('username', () {
      test('returns error when null', () {
        expect(Validators.username(null), isNotNull);
      });

      test('returns error when empty', () {
        expect(Validators.username(''), isNotNull);
      });

      test('returns error when too short', () {
        expect(Validators.username('ab'), isNotNull);
      });

      test('returns error when too long', () {
        expect(Validators.username('a' * 31), isNotNull);
      });

      test('returns error for invalid characters', () {
        expect(Validators.username('user@name'), isNotNull);
      });

      test('returns error for spaces', () {
        expect(Validators.username('user name'), isNotNull);
      });

      test('returns null for valid username', () {
        expect(Validators.username('user_name'), isNull);
      });

      test('returns null for username with numbers', () {
        expect(Validators.username('user123'), isNull);
      });
    });

    // ============================================
    // PHONE
    // ============================================
    group('phone', () {
      test('returns error when null', () {
        expect(Validators.phone(null), isNotNull);
      });

      test('returns error when empty', () {
        expect(Validators.phone(''), isNotNull);
      });

      test('returns error for too short number', () {
        expect(Validators.phone('123'), isNotNull);
      });

      test('returns null for valid phone', () {
        expect(Validators.phone('+1234567890'), isNull);
      });

      test('returns null for phone with dashes', () {
        expect(Validators.phone('+1-234-567-8901'), isNull);
      });
    });

    // ============================================
    // MIN LENGTH
    // ============================================
    group('minLength', () {
      test('returns error when null', () {
        expect(Validators.minLength(null, 3, 'Field'), isNotNull);
      });

      test('returns error when too short', () {
        expect(Validators.minLength('ab', 3, 'Field'), isNotNull);
      });

      test('returns null when exactly min length', () {
        expect(Validators.minLength('abc', 3, 'Field'), isNull);
      });

      test('returns null when longer than min', () {
        expect(Validators.minLength('abcdef', 3, 'Field'), isNull);
      });
    });

    // ============================================
    // MAX LENGTH
    // ============================================
    group('maxLength', () {
      test('returns null when null', () {
        expect(Validators.maxLength(null, 10, 'Field'), isNull);
      });

      test('returns null when within limit', () {
        expect(Validators.maxLength('hello', 10, 'Field'), isNull);
      });

      test('returns error when exceeds limit', () {
        expect(Validators.maxLength('hello world!', 5, 'Field'), isNotNull);
      });
    });

    // ============================================
    // URL
    // ============================================
    group('url', () {
      test('returns null when null (optional)', () {
        expect(Validators.url(null), isNull);
      });

      test('returns null when empty (optional)', () {
        expect(Validators.url(''), isNull);
      });

      test('returns null for valid URL with https', () {
        expect(Validators.url('https://example.com'), isNull);
      });

      test('returns null for valid URL with http', () {
        expect(Validators.url('http://example.com'), isNull);
      });

      test('returns error for invalid URL', () {
        expect(Validators.url('not a url'), isNotNull);
      });
    });
  });
}
