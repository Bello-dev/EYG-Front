import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omundu/features/auth/providers/profile_setup_provider.dart';

void main() {
  group('ProfileSetupState mentor selection', () {
    test(
      'can continue without a mentor and change back to manual selection',
      () {
        final container = ProviderContainer();
        addTearDown(container.dispose);
        container.read(profileSetupProvider.notifier).continueWithoutMentor();
        expect(
          container.read(profileSetupProvider).mentorSelectionMode,
          'skip',
        );
        expect(
          container.read(profileSetupProvider).isMentorSelectionComplete,
          isTrue,
        );

        container.read(profileSetupProvider.notifier).setManualMentor('');
        expect(
          container.read(profileSetupProvider).isMentorSelectionComplete,
          isFalse,
        );
      },
    );
    test('assignment request allows completion without immediate mentor', () {
      const state = ProfileSetupState(mentorSelectionMode: 'request');
      expect(state.isMentorSelectionComplete, isTrue);
    });
    test('manual mode is complete when a mentor is selected', () {
      const state = ProfileSetupState(
        mentorSelectionMode: 'manual',
        mentorId: 'mentor-1',
      );

      expect(state.isMentorSelectionComplete, isTrue);
    });

    test('auto mode is complete when a locality is provided', () {
      const state = ProfileSetupState(
        mentorSelectionMode: 'auto',
        locality: 'Akwa',
      );

      expect(state.isMentorSelectionComplete, isTrue);
    });

    test('auto mode is complete when GPS coordinates are available', () {
      const state = ProfileSetupState(
        mentorSelectionMode: 'auto',
        latitude: 4.0483,
        longitude: 9.7043,
      );

      expect(state.isMentorSelectionComplete, isTrue);
    });
  });

  group('ProfileSetupState profile location', () {
    test('is complete when country and city are provided', () {
      const state = ProfileSetupState(countryCode: 'CH', city: 'Lausanne');

      expect(state.isLocationComplete, isTrue);
    });

    test('requires both country and city', () {
      const missingCountry = ProfileSetupState(city: 'Genève');
      const missingCity = ProfileSetupState(countryCode: 'CH');

      expect(missingCountry.isLocationComplete, isFalse);
      expect(missingCity.isLocationComplete, isFalse);
    });
  });

  group('ProfileSetupState contact fields', () {
    test('stores complementary email and phone', () {
      const state = ProfileSetupState(
        email: 'a@test.com',
        phone: '+237655000000',
      );

      expect(state.email, 'a@test.com');
      expect(state.phone, '+237655000000');
    });
  });

  group('ProfileSetupState autonomous mentee age', () {
    test('accepts ages from 13 without an upper limit', () {
      expect(
        const ProfileSetupState(estimatedAge: 13).isEligibleMenteeAge,
        isTrue,
      );
      expect(
        const ProfileSetupState(estimatedAge: 30).isEligibleMenteeAge,
        isTrue,
      );
      expect(
        const ProfileSetupState(estimatedAge: 75).isEligibleMenteeAge,
        isTrue,
      );
    });

    test('rejects missing or underage values', () {
      expect(const ProfileSetupState().isEligibleMenteeAge, isFalse);
      expect(
        const ProfileSetupState(estimatedAge: 12).isEligibleMenteeAge,
        isFalse,
      );
    });

    test('clears a previously entered age', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(profileSetupProvider.notifier)
        ..setEstimatedAge(18)
        ..setEstimatedAge(null);

      expect(container.read(profileSetupProvider).estimatedAge, isNull);
      expect(container.read(profileSetupProvider).isEligibleMenteeAge, isFalse);
    });
  });
}
