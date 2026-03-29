import 'package:flutter/material.dart';

import '../model/training_models.dart';

/// Training Center ViewModel
///
/// Manages state for the Training Center screen —
/// current course, module list, filtering, and async actions.
class TrainingViewModel extends ChangeNotifier {
  // ============================================
  // STATE
  // ============================================

  TrainingState _state = TrainingState.initial;
  String? _errorMessage;
  bool _isLoading = false;

  CurrentCourse? _currentCourse;
  List<TrainingModule> _modules = [];
  ModuleFilter _selectedFilter = ModuleFilter.all;

  // ============================================
  // GETTERS
  // ============================================

  TrainingState get state => _state;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _isLoading;

  CurrentCourse? get currentCourse => _currentCourse;
  List<TrainingModule> get allModules => _modules;
  ModuleFilter get selectedFilter => _selectedFilter;

  /// Filtered modules based on the active filter chip.
  List<TrainingModule> get filteredModules {
    switch (_selectedFilter) {
      case ModuleFilter.inProgress:
        return _modules
            .where((m) => m.status == ModuleStatus.inProgress)
            .toList();
      case ModuleFilter.downloaded:
        return _modules.where((m) => m.isDownloaded).toList();
      case ModuleFilter.all:
        return _modules;
    }
  }

  /// All available filter options.
  List<ModuleFilter> get filters => ModuleFilter.values;

  /// Whether there is an active course to show.
  bool get hasCurrentCourse => _currentCourse != null;

  // ============================================
  // INITIALISATION
  // ============================================

  /// Load training data (courses + modules) from storage / API.
  Future<void> loadTrainingData() async {
    _state = TrainingState.loading;
    _isLoading = true;
    notifyListeners();

    try {
      // TODO: Replace with actual API call
      await Future.delayed(const Duration(milliseconds: 300));

      _currentCourse = const CurrentCourse(
        id: 'course_001',
        title: 'Mentorship Basics',
        lessonTitle: 'Lesson 3: Active Listening Techniques',
        progress: 0.6,
        moduleId: 'module_002',
      );

      _modules = const [
        TrainingModule(
          id: 'module_001',
          icon: Icons.security,
          iconBgColor: Color(0xFFE6F9F0),
          iconColor: Color(0xFF27AE60),
          title: 'Safety First',
          description: 'Essential protocols for mentor safety',
          status: ModuleStatus.completed,
          isDownloaded: true,
        ),
        TrainingModule(
          id: 'module_002',
          icon: Icons.school_outlined,
          iconBgColor: Color(0xFFF0ECFF),
          iconColor: Color(0xFF7C3AED),
          title: 'Mentorship Basics',
          description: 'Building trust and setting goals',
          status: ModuleStatus.inProgress,
          progress: 0.6,
          lessonCurrent: 3,
          lessonTotal: 5,
        ),
        TrainingModule(
          id: 'module_003',
          icon: Icons.devices_outlined,
          iconBgColor: Color(0xFFEFF6FF),
          iconColor: Color(0xFF2CB5EA),
          title: 'Digital Literacy',
          description: 'Navigating online resources',
          status: ModuleStatus.notStarted,
        ),
        TrainingModule(
          id: 'module_004',
          icon: Icons.lock_outline,
          iconBgColor: Color(0xFFF5F5F5),
          iconColor: Color(0xFFAAAAAA),
          title: 'Advanced Leadership',
          description: 'Complete basics to unlock',
          status: ModuleStatus.locked,
        ),
      ];

      _state = TrainingState.loaded;
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load training data';
      _state = TrainingState.error;
      _isLoading = false;
      notifyListeners();
    }
  }

  // ============================================
  // FILTER
  // ============================================

  /// Change the active module filter.
  void setFilter(ModuleFilter filter) {
    if (_selectedFilter == filter) return;
    _selectedFilter = filter;
    notifyListeners();
  }

  /// Set filter by index (for chip bar convenience).
  void setFilterByIndex(int index) {
    if (index >= 0 && index < ModuleFilter.values.length) {
      setFilter(ModuleFilter.values[index]);
    }
  }

  // ============================================
  // MODULE ACTIONS
  // ============================================

  /// Resume / open the current course.
  void resumeCurrentCourse() {
    if (_currentCourse == null) return;
    // TODO: Navigate to lesson player
    debugPrint('Resume course: ${_currentCourse!.title}');
  }

  /// Open a specific module (if accessible).
  void openModule(TrainingModule module) {
    if (!module.status.isAccessible) return;
    // TODO: Navigate to module detail
    debugPrint('Open module: ${module.title}');
  }

  /// Toggle the downloaded state for a module (offline sync).
  Future<void> toggleDownload(TrainingModule module) async {
    final index = _modules.indexWhere((m) => m.id == module.id);
    if (index == -1) return;

    // Optimistic update
    _modules = List.of(_modules);
    _modules[index] = module.copyWith(isDownloaded: !module.isDownloaded);
    notifyListeners();

    try {
      // TODO: Perform actual download / remove
      await Future.delayed(const Duration(milliseconds: 500));
    } catch (e) {
      // Rollback
      _modules = List.of(_modules);
      _modules[index] = module;
      _errorMessage = 'Download failed';
      notifyListeners();
    }
  }

  // ============================================
  // HELPERS
  // ============================================

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }
}

/// Training screen state enumeration.
enum TrainingState {
  initial,
  loading,
  loaded,
  error,
}
