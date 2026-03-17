import 'package:flutter/foundation.dart';

import '../model/user_model.dart';

/// Profile Setup ViewModel
///
/// Manages the profile setup flow after OTP verification.
/// Handles "Tell us about yourself" and "A bit more detail" screens.
class ProfileSetupViewModel extends ChangeNotifier {
  // ============================================
  // STATE
  // ============================================

  ProfileSetupStep _currentStep = ProfileSetupStep.basicInfo;
  bool _isLoading = false;
  String? _errorMessage;

  // Basic Info (Step 1 - "Tell us about yourself")
  String _fullName = '';
  String _location = '';
  String _educationLevel = '';
  String _language = 'English';

  // Additional Details (Step 2 - "A bit more detail")
  String _email = '';
  String _occupation = '';
  String _institution = '';
  UserRole _userRole = UserRole.mentor;

  // ============================================
  // GETTERS
  // ============================================

  ProfileSetupStep get currentStep => _currentStep;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // Basic Info
  String get fullName => _fullName;
  String get location => _location;
  String get educationLevel => _educationLevel;
  String get language => _language;

  // Additional Details
  String get email => _email;
  String get occupation => _occupation;
  String get institution => _institution;
  UserRole get userRole => _userRole;

  // Validation
  bool get isBasicInfoComplete =>
      _fullName.isNotEmpty && _location.isNotEmpty && _educationLevel.isNotEmpty;

  bool get isAdditionalDetailsComplete => _email.isNotEmpty;

  // ============================================
  // SETTERS - Basic Info
  // ============================================

  void setFullName(String value) {
    _fullName = value;
    _errorMessage = null;
    notifyListeners();
  }

  void setLocation(String value) {
    _location = value;
    notifyListeners();
  }

  void setEducationLevel(String value) {
    _educationLevel = value;
    notifyListeners();
  }

  void setLanguage(String value) {
    _language = value;
    notifyListeners();
  }

  // ============================================
  // SETTERS - Additional Details
  // ============================================

  void setEmail(String value) {
    _email = value;
    notifyListeners();
  }

  void setOccupation(String value) {
    _occupation = value;
    notifyListeners();
  }

  void setInstitution(String value) {
    _institution = value;
    notifyListeners();
  }

  void setUserRole(UserRole role) {
    _userRole = role;
    notifyListeners();
  }

  // ============================================
  // NAVIGATION
  // ============================================

  void goToNextStep() {
    if (_currentStep == ProfileSetupStep.basicInfo && isBasicInfoComplete) {
      _currentStep = ProfileSetupStep.additionalDetails;
      notifyListeners();
    }
  }

  void goToPreviousStep() {
    if (_currentStep == ProfileSetupStep.additionalDetails) {
      _currentStep = ProfileSetupStep.basicInfo;
      notifyListeners();
    }
  }

  // ============================================
  // SUBMIT
  // ============================================

  /// Complete profile setup and create user profile
  Future<bool> completeSetup() async {
    if (!isBasicInfoComplete || !isAdditionalDetailsComplete) {
      _errorMessage = 'Please fill in all required fields';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // TODO: Submit profile data to backend
      await Future.delayed(const Duration(seconds: 2));

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to create profile. Please try again.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Get the completed user model
  UserModel toUserModel(String id, String phone) {
    return UserModel(
      id: id,
      phone: phone,
      email: _email.isNotEmpty ? _email : null,
      displayName: _fullName,
      firstName: _fullName.split(' ').first,
      lastName: _fullName.split(' ').length > 1 ? _fullName.split(' ').last : null,
      role: _userRole,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  // ============================================
  // RESET
  // ============================================

  void reset() {
    _currentStep = ProfileSetupStep.basicInfo;
    _isLoading = false;
    _errorMessage = null;
    _fullName = '';
    _location = '';
    _educationLevel = '';
    _language = 'English';
    _email = '';
    _occupation = '';
    _institution = '';
    _userRole = UserRole.mentor;
    notifyListeners();
  }

  @override
  void dispose() {
    super.dispose();
  }
}

/// Profile setup steps
enum ProfileSetupStep {
  basicInfo,        // "Tell us about yourself"
  additionalDetails, // "A bit more detail"
}

/// Education levels for dropdown
abstract class EducationLevels {
  static const List<String> levels = [
    'Primary School',
    'Junior Secondary',
    'Senior Secondary',
    'Undergraduate',
    'Graduate',
    'Postgraduate',
    'Other',
  ];
}

/// Languages for dropdown
abstract class SupportedLanguages {
  static const List<String> languages = [
    'English',
    'French',
    'Pidgin',
    'Hausa',
    'Yoruba',
    'Igbo',
    'Other',
  ];
}
