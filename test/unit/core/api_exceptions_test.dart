import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/core/network/api_exceptions.dart';

void main() {
  group('ApiException', () {
    test('creates with required message', () {
      const exception = ApiException(message: 'Test error');
      expect(exception.message, 'Test error');
      expect(exception.statusCode, isNull);
      expect(exception.data, isNull);
    });

    test('creates with all parameters', () {
      const exception = ApiException(
        message: 'Test error',
        statusCode: 500,
        data: {'key': 'value'},
      );
      expect(exception.statusCode, 500);
      expect(exception.data, isNotNull);
    });

    test('toString includes message and status', () {
      const exception = ApiException(message: 'Test', statusCode: 400);
      expect(exception.toString(), contains('Test'));
      expect(exception.toString(), contains('400'));
    });
  });

  group('NetworkException', () {
    test('has default message', () {
      const exception = NetworkException();
      expect(exception.message, contains('connect'));
    });
  });

  group('ServerException', () {
    test('has default message', () {
      const exception = ServerException();
      expect(exception.message, contains('try again'));
    });

    test('accepts custom status code', () {
      const exception = ServerException(statusCode: 503);
      expect(exception.statusCode, 503);
    });
  });

  group('UnauthorizedException', () {
    test('has status code 401', () {
      const exception = UnauthorizedException();
      expect(exception.statusCode, 401);
    });

    test('has default message', () {
      const exception = UnauthorizedException();
      expect(exception.message, contains('Session'));
    });
  });

  group('ForbiddenException', () {
    test('has status code 403', () {
      const exception = ForbiddenException();
      expect(exception.statusCode, 403);
    });
  });

  group('NotFoundException', () {
    test('has status code 404', () {
      const exception = NotFoundException();
      expect(exception.statusCode, 404);
    });
  });

  group('ValidationException', () {
    test('has status code 400', () {
      const exception = ValidationException();
      expect(exception.statusCode, 400);
    });

    test('getFieldError returns first error for field', () {
      const exception = ValidationException(
        fieldErrors: {
          'email': ['Email is required', 'Invalid format'],
          'name': ['Name is required'],
        },
      );

      expect(exception.getFieldError('email'), 'Email is required');
      expect(exception.getFieldError('name'), 'Name is required');
      expect(exception.getFieldError('phone'), isNull);
    });

    test('allErrors returns concatenated errors', () {
      const exception = ValidationException(
        fieldErrors: {
          'email': ['Email is required'],
          'name': ['Name is required'],
        },
      );

      final errors = exception.allErrors;
      expect(errors, contains('email'));
      expect(errors, contains('name'));
    });

    test('allErrors returns message when no field errors', () {
      const exception = ValidationException(message: 'Validation failed');
      expect(exception.allErrors, 'Validation failed');
    });

    test('allErrors returns message for empty field errors', () {
      const exception = ValidationException(
        message: 'Validation failed',
        fieldErrors: {},
      );
      expect(exception.allErrors, 'Validation failed');
    });
  });

  group('TimeoutException', () {
    test('has default message', () {
      const exception = TimeoutException();
      expect(exception.message, contains('too long'));
    });
  });

  group('RateLimitException', () {
    test('has status code 429', () {
      const exception = RateLimitException();
      expect(exception.statusCode, 429);
    });

    test('stores retryAfterSeconds', () {
      const exception = RateLimitException(retryAfterSeconds: 30);
      expect(exception.retryAfterSeconds, 30);
    });

    test('retryAfterSeconds is null by default', () {
      const exception = RateLimitException();
      expect(exception.retryAfterSeconds, isNull);
    });
  });
}
