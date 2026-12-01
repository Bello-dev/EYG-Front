import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omundu/core/di/current_user_provider.dart';
import 'package:omundu/core/di/service_locator.dart';
import 'package:omundu/features/auth/providers/otp_provider.dart';
import 'package:omundu/repositories/auth_repository.dart';

class _AuthRepositoryFake extends Fake implements AuthRepository {
  @override
  Future<AuthResult> verifyOtp({
    required String identifier,
    required String otpCode,
    required bool isEmail,
  }) async => const AuthResult(isNewUser: true);
}

void main() {
  test('refreshes /auth/me after successful OTP verification', () async {
    var currentUserRequests = 0;
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(_AuthRepositoryFake()),
        currentUserProvider.overrideWith((ref) async {
          currentUserRequests++;
          return null;
        }),
      ],
    );
    addTearDown(container.dispose);

    container.read(otpProvider.notifier)
      ..setEmail('learner@example.com')
      ..setOtpCode('123456');

    expect(await container.read(otpProvider.notifier).verifyOtp(), isTrue);
    expect(currentUserRequests, greaterThanOrEqualTo(1));
    expect(container.read(otpProvider).isNewUser, isTrue);
  });
}
