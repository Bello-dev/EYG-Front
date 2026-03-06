import 'package:flutter/foundation.dart';

import '../model/user_model.dart';

/// Authentication ViewModel
///
/// Manages authentication state and user interactions for login, register, and password recovery.
class AuthViewModel extends ChangeNotifier {
  // ============================================
  // STATE
  // ============================================

  AuthState _state = AuthState.initial;
  UserModel? _user;
  String? _errorMessage;
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  // Form field values
  String _email = '';
  String _password = '';
  String _confirmPassword = '';
  String _displayName = '';

  // ============================================
  // GETTERS
  // ============================================

  /// Current authentication state
  AuthState get state => _state;

  /// Current authenticated user
  UserModel? get user => _user;

  /// Error message if any
  String? get errorMessage => _errorMessage;

  /// Loading state
  bool get isLoading => _isLoading;

  /// Password visibility
  bool get obscurePassword => _obscurePassword;

  /// Confirm password visibility
  bool get obscureConfirmPassword => _obscureConfirmPassword;

  /// Check if user is authenticated
  bool get isAuthenticated => _user != null && _state == AuthState.authenticated;

  /// Email value
  String get email => _email;

  /// Password value
  String get password => _password;

  // ============================================
  // SETTERS FOR FORM FIELDS
  // ============================================

  void setEmail(String value) {
    _email = value;
    _clearError();
  }

  void setPassword(String value) {
    _password = value;
    _clearError();
  }

  void setConfirmPassword(String value) {
    _confirmPassword = value;
    _clearError();
  }

  void setDisplayName(String value) {
    _displayName = value;
    _clearError();
  }

  // ============================================
  // UI ACTIONS
  // ============================================

  /// Toggle password visibility
  void togglePasswordVisibility() {
    _obscurePassword = !_obscurePassword;
    notifyListeners();
  }

  /// Toggle confirm password visibility
  void toggleConfirmPasswordVisibility() {
    _obscureConfirmPassword = !_obscureConfirmPassword;
    notifyListeners();
  }

  /// Clear error message
  void _clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  /// Clear all form fields
  void clearForm() {
    _email = '';
    _password = '';
    _confirmPassword = '';
    _displayName = '';
    _errorMessage = null;
    _obscurePassword = true;
    _obscureConfirmPassword = true;
    notifyListeners();
  }

  // ============================================
  // AUTHENTICATION ACTIONS
  // ============================================

  /// Sign in with email and password
  Future<bool> signIn() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // TODO: Implement actual authentication logic
      await Future.delayed(const Duration(seconds: 1));

      // Simulate successful login
      _user = UserModel(
        id: 'user_123',
        phone: '',
        email: _email.isNotEmpty ? _email : null,
        displayName: _displayName.isNotEmpty ? _displayName : _email.split('@').first,
        role: UserRole.mentor,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      _state = AuthState.authenticated;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to sign in. Please check your credentials.';
      _state = AuthState.error;
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Register with email and password
  Future<bool> register() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // Validate passwords match
      if (_password != _confirmPassword) {
        _errorMessage = 'Passwords do not match';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // TODO: Implement actual registration logic
      await Future.delayed(const Duration(seconds: 1));

      // Simulate successful registration
      _user = UserModel(
        id: 'user_123',
        phone: '',
        email: _email.isNotEmpty ? _email : null,
        displayName: _displayName,
        role: UserRole.mentor,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      _state = AuthState.authenticated;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to create account. Please try again.';
      _state = AuthState.error;
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Send password reset email
  Future<bool> sendPasswordReset() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // TODO: Implement actual password reset logic
      await Future.delayed(const Duration(seconds: 1));

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to send reset email. Please try again.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Sign out current user
  Future<void> signOut() async {
    _isLoading = true;
    notifyListeners();

    try {
      // TODO: Implement actual sign out logic
      await Future.delayed(const Duration(milliseconds: 500));

      _user = null;
      _state = AuthState.unauthenticated;
      clearForm();
    } catch (e) {
      _errorMessage = 'Failed to sign out';
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Check current auth state (on app start)
  Future<void> checkAuthState() async {
    _state = AuthState.loading;
    notifyListeners();

    try {
      // TODO: Check stored auth tokens / session
      await Future.delayed(const Duration(milliseconds: 500));

      // For now, assume unauthenticated
      _state = AuthState.unauthenticated;
    } catch (e) {
      _state = AuthState.unauthenticated;
    }

    notifyListeners();
  }

  // ============================================
  // CLEANUP
  // ============================================

  @override
  void dispose() {
    // Cleanup resources if needed
    super.dispose();
  }
}

/// Authentication state enumeration
enum AuthState {
  initial,
  loading,
  authenticated,
  unauthenticated,
  error,
}
