import 'package:flutter/foundation.dart';

import '../../mentees/model/mentee_model.dart';
import '../model/supervision_link_model.dart';

/// Mentorship ViewModel (Legacy ChangeNotifier)
///
/// Manages mentorship-related state for mentees and supervision links.
/// Prefer using the Riverpod [mentorshipProvider] instead.
class MentorshipViewModel extends ChangeNotifier {
  // ============================================
  // STATE
  // ============================================

  bool _isLoading = false;
  String? _errorMessage;
  List<MenteeModel> _mentees = [];
  List<SupervisionLinkModel> _supervisionLinks = [];
  MenteeModel? _selectedMentee;

  // Filter state
  String _searchQuery = '';

  // ============================================
  // GETTERS
  // ============================================

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<MenteeModel> get mentees => _filteredMentees;
  List<SupervisionLinkModel> get supervisionLinks => _supervisionLinks;
  MenteeModel? get selectedMentee => _selectedMentee;
  String get searchQuery => _searchQuery;

  /// Get filtered mentees based on search query
  List<MenteeModel> get _filteredMentees {
    if (_searchQuery.isEmpty) return _mentees;

    final query = _searchQuery.toLowerCase();
    return _mentees.where((mentee) {
      return mentee.fullName.toLowerCase().contains(query) ||
          (mentee.schoolName?.toLowerCase().contains(query) ?? false);
    }).toList();
  }

  // ============================================
  // FILTER ACTIONS
  // ============================================

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    notifyListeners();
  }

  // ============================================
  // MENTEE ACTIONS
  // ============================================

  /// Load all mentees
  Future<void> loadMentees() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // TODO: Fetch mentees from mentor repository
      await Future.delayed(const Duration(seconds: 1));
      _mentees = []; // Populate from API
    } catch (e) {
      _errorMessage = 'Failed to load mentees';
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Select a mentee
  void selectMentee(MenteeModel mentee) {
    _selectedMentee = mentee;
    notifyListeners();
  }

  /// Clear selected mentee
  void clearSelectedMentee() {
    _selectedMentee = null;
    notifyListeners();
  }

  // ============================================
  // SUPERVISION LINK ACTIONS
  // ============================================

  /// Load supervision links
  Future<void> loadSupervisionLinks() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // TODO: Fetch links from mentor repository
      await Future.delayed(const Duration(seconds: 1));
      _supervisionLinks = [];
    } catch (e) {
      _errorMessage = 'Failed to load supervision links';
    }

    _isLoading = false;
    notifyListeners();
  }

  // ============================================
  // CLEANUP
  // ============================================

  @override
  void dispose() {
    super.dispose();
  }
}
