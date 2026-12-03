import 'dart:typed_data';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/service_locator.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/network/api_exceptions.dart';
import '../../mentorship/model/mentor_status_model.dart';

/// Profile setup steps
enum ProfileSetupStep { basicInfo, additionalDetails }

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
    this.email = '',
    this.phone = '',
    this.mentorSelectionMode = '',
    this.mentorId,
    this.locality = '',
    this.countryCode = '',
    this.city = '',
    this.estimatedAge,
    this.latitude,
    this.longitude,
    this.profilePhotoBytes,
    this.profilePhotoFilename,
    this.profilePhotoMimeType,
  });
  final ProfileSetupStep currentStep;
  final bool isLoading;
  final String? errorMessage;

  final String displayName;
  final String firstName;
  final String lastName;
  final String bio;
  final String email;
  final String phone;
  final String mentorSelectionMode;
  final String? mentorId;
  final String locality;
  final String countryCode;
  final String city;
  final int? estimatedAge;
  final double? latitude;
  final double? longitude;
  final Uint8List? profilePhotoBytes;
  final String? profilePhotoFilename;
  final String? profilePhotoMimeType;

  bool get isBasicInfoComplete => displayName.isNotEmpty;

  bool get isAdditionalDetailsComplete =>
      firstName.isNotEmpty && lastName.isNotEmpty;

  bool get isMentorSelectionComplete {
    final mode = mentorSelectionMode.toLowerCase();
    if (mode == 'manual') {
      return mentorId != null && mentorId!.isNotEmpty;
    }
    if (mode == 'auto') {
      return locality.trim().isNotEmpty ||
          (latitude != null && longitude != null);
    }
    if (mode == 'request' || mode == 'skip') return true;
    return false;
  }

  bool get isLocationComplete =>
      countryCode.trim().length == 2 && city.trim().isNotEmpty;

  bool get isEligibleMenteeAge => estimatedAge != null && estimatedAge! >= 13;

  ProfileSetupState copyWith({
    ProfileSetupStep? currentStep,
    bool? isLoading,
    String? errorMessage,
    String? displayName,
    String? firstName,
    String? lastName,
    String? bio,
    String? email,
    String? phone,
    String? mentorSelectionMode,
    String? mentorId,
    String? locality,
    String? countryCode,
    String? city,
    int? estimatedAge,
    double? latitude,
    double? longitude,
    Uint8List? profilePhotoBytes,
    String? profilePhotoFilename,
    String? profilePhotoMimeType,
    bool clearProfilePhoto = false,
    bool clearEstimatedAge = false,
  }) => ProfileSetupState(
    currentStep: currentStep ?? this.currentStep,
    isLoading: isLoading ?? this.isLoading,
    errorMessage: errorMessage,
    displayName: displayName ?? this.displayName,
    firstName: firstName ?? this.firstName,
    lastName: lastName ?? this.lastName,
    bio: bio ?? this.bio,
    email: email ?? this.email,
    phone: phone ?? this.phone,
    mentorSelectionMode: mentorSelectionMode ?? this.mentorSelectionMode,
    mentorId: mentorId ?? this.mentorId,
    locality: locality ?? this.locality,
    countryCode: countryCode ?? this.countryCode,
    city: city ?? this.city,
    estimatedAge: clearEstimatedAge ? null : estimatedAge ?? this.estimatedAge,
    latitude: latitude ?? this.latitude,
    longitude: longitude ?? this.longitude,
    profilePhotoBytes: clearProfilePhoto
        ? null
        : profilePhotoBytes ?? this.profilePhotoBytes,
    profilePhotoFilename: clearProfilePhoto
        ? null
        : profilePhotoFilename ?? this.profilePhotoFilename,
    profilePhotoMimeType: clearProfilePhoto
        ? null
        : profilePhotoMimeType ?? this.profilePhotoMimeType,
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

  void setNameFields({
    required String displayName,
    required String firstName,
    required String lastName,
  }) => state = state.copyWith(
    displayName: displayName,
    firstName: firstName,
    lastName: lastName,
  );

  void setContactFields({String? email, String? phone}) =>
      state = state.copyWith(email: email, phone: phone);

  void setBio(String value) => state = state.copyWith(bio: value);

  void setLocality(String value) => state = state.copyWith(locality: value);

  void setCountryCode(String value) =>
      state = state.copyWith(countryCode: value.trim().toUpperCase());

  void setCity(String value) => state = state.copyWith(city: value.trim());

  void setEstimatedAge(int? value) => state = state.copyWith(
    estimatedAge: value,
    clearEstimatedAge: value == null,
  );

  void setCoordinates({required double latitude, required double longitude}) {
    state = state.copyWith(latitude: latitude, longitude: longitude);
  }

  void setProfilePhoto({
    required Uint8List bytes,
    required String filename,
    required String mimeType,
  }) {
    state = state.copyWith(
      profilePhotoBytes: bytes,
      profilePhotoFilename: filename,
      profilePhotoMimeType: mimeType,
    );
  }

  void clearProfilePhoto() {
    state = state.copyWith(clearProfilePhoto: true);
  }

  void setManualMentor(String mentorProfileId) {
    state = state.copyWith(
      mentorSelectionMode: 'manual',
      mentorId: mentorProfileId,
    );
  }

  void setAutoMentorAssignment(String locality) {
    state = state.copyWith(mentorSelectionMode: 'auto', locality: locality);
  }

  void requestMentorAssignment({String? locality}) {
    state = state.copyWith(mentorSelectionMode: 'request', locality: locality);
  }

  void continueWithoutMentor() {
    state = state.copyWith(mentorSelectionMode: 'skip');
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
  Future<bool> completeSetup({bool requiresMentorSelection = true}) async {
    if (!state.isBasicInfoComplete) {
      state = state.copyWith(errorMessage: tr('profile_setup.name_required'));
      return false;
    }

    if (state.bio.length > 1000) {
      state = state.copyWith(
        errorMessage: tr('additional_details.bio_too_long'),
      );
      return false;
    }

    if (!state.isLocationComplete) {
      state = state.copyWith(
        errorMessage: tr('additional_details.profile_location_required'),
      );
      return false;
    }

    if (requiresMentorSelection && !state.isMentorSelectionComplete) {
      state = state.copyWith(
        errorMessage: tr('additional_details.mentor_selection_required'),
      );
      return false;
    }

    if (requiresMentorSelection && !state.isEligibleMenteeAge) {
      state = state.copyWith(
        errorMessage: tr('additional_details.age_required'),
      );
      return false;
    }

    state = state.copyWith(isLoading: true);

    try {
      final authRepo = _ref.read(authRepositoryProvider);
      String? photoUrl;
      if (state.profilePhotoBytes != null &&
          state.profilePhotoFilename != null &&
          state.profilePhotoMimeType != null) {
        photoUrl = await authRepo.uploadProfilePhoto(
          bytes: state.profilePhotoBytes!,
          filename: state.profilePhotoFilename!,
          mimeType: state.profilePhotoMimeType!,
        );
      }

      await authRepo.completeProfile(
        displayName: state.displayName,
        firstName: state.firstName.isNotEmpty ? state.firstName : null,
        lastName: state.lastName.isNotEmpty ? state.lastName : null,
        bio: state.bio.isNotEmpty ? state.bio : null,
        photoUrl: photoUrl,
        mentorSelectionMode: requiresMentorSelection
            ? state.mentorSelectionMode
            : null,
        mentorId:
            requiresMentorSelection && state.mentorSelectionMode == 'manual'
            ? state.mentorId
            : null,
        locality:
            requiresMentorSelection &&
                state.mentorSelectionMode != 'skip' &&
                state.locality.isNotEmpty
            ? state.locality
            : null,
        countryCode: state.countryCode,
        city: state.city,
        latitude: requiresMentorSelection && state.mentorSelectionMode != 'skip'
            ? state.latitude
            : null,
        longitude:
            requiresMentorSelection && state.mentorSelectionMode != 'skip'
            ? state.longitude
            : null,
        age: requiresMentorSelection ? state.estimatedAge : null,
        email: state.email.isNotEmpty ? state.email : null,
        phone: state.phone.isNotEmpty ? state.phone : null,
      );

      state = state.copyWith(isLoading: false);
      return true;
    } on ApiException catch (e) {
      AppLogger.e('Failed to complete profile setup', e);
      state = state.copyWith(errorMessage: e.message, isLoading: false);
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
