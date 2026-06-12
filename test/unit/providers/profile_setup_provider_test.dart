import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/features/auth/providers/profile_setup_provider.dart';

void main() {
  group('ProfileSetupState mentor selection', () {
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
}
