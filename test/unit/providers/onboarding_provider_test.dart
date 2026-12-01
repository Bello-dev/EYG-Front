import 'package:flutter_test/flutter_test.dart';
import 'package:omundu/features/onboarding/providers/onboarding_provider.dart';
import 'package:omundu/services/storage_service.dart';

class FailingOnboardingStorage extends Fake implements StorageService {
  @override
  Future<void> setOnboardingComplete() async {
    throw StateError('Keychain unavailable');
  }
}

void main() {
  test(
    'onboarding completion clears loading state when storage fails',
    () async {
      final notifier = OnboardingNotifier(FailingOnboardingStorage());
      addTearDown(notifier.dispose);

      await expectLater(notifier.complete(), throwsStateError);

      expect(notifier.state.isLoading, isFalse);
    },
  );
}
