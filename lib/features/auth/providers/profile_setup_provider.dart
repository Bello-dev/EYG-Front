import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/service_locator.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/network/api_exceptions.dart';
import '../../mentorship/model/mentor_status_model.dart';

/// Profile setup steps
enum ProfileSetupStep {
  basicInfo,
  additionalDetails,
}

/// Profile Setup State
class ProfileSetupState {
  const ProfileSetupState({
    this.currentStep = ProfileSetupStep.basicInfo,
    this.isLoading = false,
    this.errorMessage,
    this.displayName = '',
    this.firstName = '',
    this.lastName = '',
    this.bio = '',
    this.mentorSelectionMode = '',
    this.mentorId,
    this.locality = '',
    this.estimatedAge,
  });
  final ProfileSetupStep currentStep;
  final bool isLoading;
  final String? errorMessage;

  final String displayName;
  final String firstName;
  final String lastName;
  final String bio;
  final String mentorSelectionMode;
  final String? mentorId;
  final String locality;
  final int? estimatedAge;

  bool get isBasicInfoComplete => displayName.isNotEmpty;

  bool get isAdditionalDetailsComplete =>
      firstName.isNotEmpty && lastName.isNotEmpty;

  bool get isMentorSelectionComplete {
    final mode = mentorSelectionMode.toLowerCase();
    if (mode == 'manual') {
      return mentorId != null && mentorId!.isNotEmpty;
    }
    if (mode == 'auto') {
      return locality.trim().isNotEmpty;
    }
    return false;
  }

  ProfileSetupState copyWith({
    ProfileSetupStep? currentStep,
    bool? isLoading,
    String? errorMessage,
    String? displayName,
    String? firstName,
    String? lastName,
    String? bio,
    String? mentorSelectionMode,
    String? mentorId,
    String? locality,
    int? estimatedAge,
  }) => ProfileSetupState(
    currentStep: currentStep ?? this.currentStep,
    isLoading: isLoading ?? this.isLoading,
    errorMessage: errorMessage,
    displayName: displayName ?? this.displayName,
    firstName: firstName ?? this.firstName,
    lastName: lastName ?? this.lastName,
    bio: bio ?? this.bio,
    mentorSelectionMode: mentorSelectionMode ?? this.mentorSelectionMode,
    mentorId: mentorId ?? this.mentorId,
    locality: locality ?? this.locality,
    estimatedAge: estimatedAge ?? this.estimatedAge,
  );
}

/// Profile Setup Notifier
class ProfileSetupNotifier extends StateNotifier<ProfileSetupState> {
  ProfileSetupNotifier(this._ref) : super(const ProfileSetupState());
  final Ref _ref;

  void setDisplayName(String value) =>
      state = state.copyWith(displayName: value);

  void setFirstName(String value) => state = state.copyWith(firstName: value);

  void setLastName(String value) => state = state.copyWith(lastName: value);

  void setBio(String value) => state = state.copyWith(bio: value);

  void setLocality(String value) => state = state.copyWith(locality: value);

  void setEstimatedAge(int? value) =>
      state = state.copyWith(estimatedAge: value);

  void setManualMentor(String mentorProfileId) {
    state = state.copyWith(
      mentorSelectionMode: 'manual',
      mentorId: mentorProfileId,
    );
  }

  void setAutoMentorAssignment(String locality) {
    state = state.copyWith(
      mentorSelectionMode: 'auto',
      locality: locality,
    );
  }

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
        errorMessage: tr('profile_setup.name_required'),
      );
      return false;
    }

    if (!state.isMentorSelectionComplete) {
      state = state.copyWith(
        errorMessage: tr('additional_details.mentor_selection_required'),
      );
      return false;
    }

    state = state.copyWith(isLoading: true);

    try {
      final authRepo = _ref.read(authRepositoryProvider);
      await authRepo.completeProfile(
        displayName: state.displayName,
        firstName: state.firstName.isNotEmpty ? state.firstName : null,
        lastName: state.lastName.isNotEmpty ? state.lastName : null,
        bio: state.bio.isNotEmpty ? state.bio : null,
        mentorSelectionMode: state.mentorSelectionMode,
        mentorId: state.mentorId,
        locality: state.locality.isNotEmpty ? state.locality : null,
        age: state.estimatedAge,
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
        errorMessage: tr('common.connection_error_short'),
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
    StateNotifierProvider<ProfileSetupNotifier, ProfileSetupState>(
      ProfileSetupNotifier.new,
    );

/// Cached mentor certification status for home dashboard.
final mentorStatusProvider = FutureProvider<MentorStatusModel>((ref) async {
  final repo = ref.watch(mentorRepositoryProvider);
  return repo.getMentorStatus();
});
