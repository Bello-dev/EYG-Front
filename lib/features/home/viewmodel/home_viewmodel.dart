import 'package:flutter/foundation.dart';

/// Home ViewModel
///
/// Manages the home/dashboard screen state.
class HomeViewModel extends ChangeNotifier {
  // ============================================
  // STATE
  // ============================================

  bool _isLoading = false;
  String? _errorMessage;
  int _selectedTabIndex = 0;

  // Dashboard data
  int _upcomingSessionsCount = 0;
  int _completedGoalsCount = 0;
  int _unreadNotificationsCount = 0;
  String? _quoteOfTheDay;

  // ============================================
  // GETTERS
  // ============================================

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  int get selectedTabIndex => _selectedTabIndex;
  int get upcomingSessionsCount => _upcomingSessionsCount;
  int get completedGoalsCount => _completedGoalsCount;
  int get unreadNotificationsCount => _unreadNotificationsCount;
  String? get quoteOfTheDay => _quoteOfTheDay;

  // ============================================
  // NAVIGATION
  // ============================================

  /// Set the selected bottom navigation tab
  void setSelectedTab(int index) {
    if (_selectedTabIndex != index) {
      _selectedTabIndex = index;
      notifyListeners();
    }
  }

  // ============================================
  // DATA LOADING
  // ============================================

  /// Load dashboard data
  Future<void> loadDashboard() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // TODO: Fetch dashboard data from repositories
      await Future.delayed(const Duration(seconds: 1));

      // Populate with mock data for now
      _upcomingSessionsCount = 2;
      _completedGoalsCount = 5;
      _unreadNotificationsCount = 3;
      _quoteOfTheDay = "Education is the passport to the future.";
    } catch (e) {
      _errorMessage = 'Failed to load dashboard';
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Refresh dashboard data
  Future<void> refresh() async {
    await loadDashboard();
  }

  // ============================================
  // CLEANUP
  // ============================================

  @override
  void dispose() {
    super.dispose();
  }
}
