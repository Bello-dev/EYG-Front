import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/service_locator.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/network/api_exceptions.dart';

/// Profile setup steps
enum ProfileSetupStep {
  basicInfo,
  additionalDetails,
}

/// Profile Setup State
class ProfileSetupState {
  final ProfileSetupStep currentStep;
  final bool isLoading;
  final String? errorMessage;

  // Required fields matching backend POST /auth/complete-profile/
  final String displayName;
  final String firstName;
  final String lastName;
  final String bio;

  const ProfileSetupState({
    this.currentStep = ProfileSetupStep.basicInfo,
    this.isLoading = false,
    this.errorMessage,
    this.displayName = '',
    this.firstName = '',
    this.lastName = '',
    this.bio = '',
  });

  bool get isBasicInfoComplete =>
      displayName.isNotEmpty;

  bool get isAdditionalDetailsComplete =>
      firstName.isNotEmpty && lastName.isNotEmpty;

  ProfileSetupState copyWith({
    ProfileSetupStep? currentStep,
    bool? isLoading,
    String? errorMessage,
    String? displayName,
    String? firstName,
    String? lastName,
    String? bio,
  }) {
    return ProfileSetupState(
      currentStep: currentStep ?? this.currentStep,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      displayName: displayName ?? this.displayName,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      bio: bio ?? this.bio,
    );
  }
}

/// Profile Setup Notifier
class ProfileSetupNotifier extends StateNotifier<ProfileSetupState> {
  final Ref _ref;

  ProfileSetupNotifier(this._ref) : super(const ProfileSetupState());

  // Setters
  void setDisplayName(String value) =>
      state = state.copyWith(displayName: value, errorMessage: null);

  void setFirstName(String value) =>
      state = state.copyWith(firstName: value);

  void setLastName(String value) =>
      state = state.copyWith(lastName: value);

  void setBio(String value) =>
      state = state.copyWith(bio: value);

  // Navigation
  void goToNextStep() {
    if (state.currentStep == ProfileSetupStep.basicInfo &&
        state.isBasicInfoComplete) {
      state = state.copyWith(currentStep: ProfileSetupStep.additionalDetails);
    }
  }

  void goToPreviousStep() {
    if (state.currentStep == ProfileSetupStep.additionalDetails) {
      state = state.copyWith(currentStep: ProfileSetupStep.basicInfo);
    }
  }

  /// Complete profile setup via POST /auth/complete-profile/
  Future<bool> completeSetup() async {
    if (!state.isBasicInfoComplete) {
      state = state.copyWith(
        errorMessage: 'Please enter a display name',
      );
      return false;
    }

    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final authRepo = _ref.read(authRepositoryProvider);
      await authRepo.completeProfile(
        displayName: state.displayName,
        firstName: state.firstName.isNotEmpty ? state.firstName : null,
        lastName: state.lastName.isNotEmpty ? state.lastName : null,
        bio: state.bio.isNotEmpty ? state.bio : null,
      );

      state = state.copyWith(isLoading: false);
      return true;
    } on ApiException catch (e) {
      AppLogger.e('Failed to complete profile setup', e);
      state = state.copyWith(
        errorMessage: e.message,
        isLoading: false,
      );
      return false;
    } catch (e) {
      AppLogger.e('Unexpected error completing profile', e);
      state = state.copyWith(
        errorMessage: 'Connection error. Please try again.',
        isLoading: false,
      );
      return false;
    }
  }

  void reset() {
    state = const ProfileSetupState();
  }
}

/// Profile setup provider
final profileSetupProvider =
    StateNotifierProvider<ProfileSetupNotifier, ProfileSetupState>((ref) {
  return ProfileSetupNotifier(ref);
});
