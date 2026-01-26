import 'package:flutter/foundation.dart';
import '../../auth/model/user_model.dart';

/// Profile ViewModel
class ProfileViewModel extends ChangeNotifier {
  bool _isLoading = false;
  bool _isEditing = false;
  String? _errorMessage;
  UserModel? _profile;

  bool get isLoading => _isLoading;
  bool get isEditing => _isEditing;
  String? get errorMessage => _errorMessage;
  UserModel? get profile => _profile;

  void setEditing(bool value) {
    _isEditing = value;
    notifyListeners();
  }

  Future<void> loadProfile(String userId) async {
    _isLoading = true;
    notifyListeners();
    try {
      await Future.delayed(const Duration(seconds: 1));
      // TODO: Fetch from repository
    } catch (e) {
      _errorMessage = 'Failed to load profile';
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<bool> updateProfile(UserModel updatedProfile) async {
    _isLoading = true;
    notifyListeners();
    try {
      await Future.delayed(const Duration(seconds: 1));
      _profile = updatedProfile;
      _isEditing = false;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to update profile';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  void setProfile(UserModel profile) {
    _profile = profile;
    notifyListeners();
  }

  @override
  void dispose() {
    super.dispose();
  }
}
