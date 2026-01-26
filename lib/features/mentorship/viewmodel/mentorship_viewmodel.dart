import 'package:flutter/foundation.dart';

import '../model/mentor_model.dart';
import '../model/session_model.dart';

/// Mentorship ViewModel
///
/// Manages mentorship-related state and interactions.
class MentorshipViewModel extends ChangeNotifier {
  // ============================================
  // STATE
  // ============================================

  bool _isLoading = false;
  String? _errorMessage;
  List<MentorModel> _mentors = [];
  List<SessionModel> _sessions = [];
  MentorModel? _selectedMentor;
  SessionModel? _selectedSession;

  // Filter state
  String _searchQuery = '';
  List<String> _selectedExpertise = [];
  bool _availableOnly = false;

  // ============================================
  // GETTERS
  // ============================================

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<MentorModel> get mentors => _filteredMentors;
  List<SessionModel> get sessions => _sessions;
  MentorModel? get selectedMentor => _selectedMentor;
  SessionModel? get selectedSession => _selectedSession;
  String get searchQuery => _searchQuery;
  List<String> get selectedExpertise => _selectedExpertise;
  bool get availableOnly => _availableOnly;

  /// Get filtered mentors based on search and filters
  List<MentorModel> get _filteredMentors {
    var result = _mentors;

    // Apply search filter
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      result = result.where((mentor) {
        return mentor.user.displayName.toLowerCase().contains(query) ||
            mentor.expertise.any((e) => e.toLowerCase().contains(query)) ||
            (mentor.tagline?.toLowerCase().contains(query) ?? false);
      }).toList();
    }

    // Apply expertise filter
    if (_selectedExpertise.isNotEmpty) {
      result = result.where((mentor) {
        return mentor.expertise.any((e) => _selectedExpertise.contains(e));
      }).toList();
    }

    // Apply availability filter
    if (_availableOnly) {
      result = result.where((mentor) => mentor.canAcceptMentees).toList();
    }

    return result;
  }

  /// Get upcoming sessions
  List<SessionModel> get upcomingSessions =>
      _sessions.where((s) => s.isUpcoming).toList()
        ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

  /// Get completed sessions
  List<SessionModel> get completedSessions =>
      _sessions.where((s) => s.status == SessionStatus.completed).toList();

  // ============================================
  // FILTER ACTIONS
  // ============================================

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void toggleExpertise(String expertise) {
    if (_selectedExpertise.contains(expertise)) {
      _selectedExpertise.remove(expertise);
    } else {
      _selectedExpertise.add(expertise);
    }
    notifyListeners();
  }

  void setAvailableOnly(bool value) {
    _availableOnly = value;
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _selectedExpertise = [];
    _availableOnly = false;
    notifyListeners();
  }

  // ============================================
  // MENTOR ACTIONS
  // ============================================

  /// Load all mentors
  Future<void> loadMentors() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // TODO: Fetch mentors from repository
      await Future.delayed(const Duration(seconds: 1));
      _mentors = []; // Populate from API
    } catch (e) {
      _errorMessage = 'Failed to load mentors';
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Select a mentor
  void selectMentor(MentorModel mentor) {
    _selectedMentor = mentor;
    notifyListeners();
  }

  /// Clear selected mentor
  void clearSelectedMentor() {
    _selectedMentor = null;
    notifyListeners();
  }

  // ============================================
  // SESSION ACTIONS
  // ============================================

  /// Load user's sessions
  Future<void> loadSessions() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // TODO: Fetch sessions from repository
      await Future.delayed(const Duration(seconds: 1));
      _sessions = []; // Populate from API
    } catch (e) {
      _errorMessage = 'Failed to load sessions';
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Book a session with a mentor
  Future<bool> bookSession({
    required String mentorId,
    required String title,
    required DateTime scheduledAt,
    int durationMinutes = 60,
    String? description,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // TODO: Create session via repository
      await Future.delayed(const Duration(seconds: 1));
      await loadSessions(); // Refresh sessions
      return true;
    } catch (e) {
      _errorMessage = 'Failed to book session';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Cancel a session
  Future<bool> cancelSession(String sessionId) async {
    _isLoading = true;
    notifyListeners();

    try {
      // TODO: Cancel session via repository
      await Future.delayed(const Duration(milliseconds: 500));
      await loadSessions();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to cancel session';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Rate a completed session
  Future<bool> rateSession(String sessionId, int rating, String? feedback) async {
    try {
      // TODO: Submit rating via repository
      await Future.delayed(const Duration(milliseconds: 500));
      await loadSessions();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to submit rating';
      notifyListeners();
      return false;
    }
  }

  // ============================================
  // CLEANUP
  // ============================================

  @override
  void dispose() {
    super.dispose();
  }
}
