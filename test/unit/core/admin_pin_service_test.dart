import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/core/auth/admin_pin_service.dart';

void main() {
  group('isValidAdminPin', () {
    test('accepts exactly 4 digits', () {
      expect(isValidAdminPin('1234'), isTrue);
      expect(isValidAdminPin('0000'), isTrue);
    });

    test('rejects invalid formats', () {
      expect(isValidAdminPin(''), isFalse);
      expect(isValidAdminPin('123'), isFalse);
      expect(isValidAdminPin('12345'), isFalse);
      expect(isValidAdminPin('12a4'), isFalse);
      expect(isValidAdminPin('12 4'), isFalse);
    });
  });

  group('AdminPinService step-up cache', () {
    late AdminPinService service;

    setUp(() {
      service = AdminPinService(Dio());
    });

    test('cached token is null until set', () {
      expect(service.cachedStepUpToken, isNull);
    });

    test('optionsWithStepUp attaches X-Admin-Step-Up when cached', () {
      service.cacheStepUpForTest(
        'tok-abc',
        DateTime.now().add(const Duration(minutes: 5)),
      );
      final options = service.optionsWithStepUp();
      expect(options.headers?[AdminPinService.stepUpHeader], 'tok-abc');
    });

    test('expired token is cleared', () {
      service.cacheStepUpForTest(
        'tok-old',
        DateTime.now().subtract(const Duration(minutes: 1)),
      );
      expect(service.cachedStepUpToken, isNull);
    });
  });
}
