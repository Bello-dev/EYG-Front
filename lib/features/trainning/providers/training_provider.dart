import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../model/training_models.dart';

/// Training State
class TrainingUIState {
  final TrainingState state;
  final String? errorMessage;
  final bool isLoading;
  final CurrentCourse? currentCourse;
  final List<TrainingModule> modules;
  final ModuleFilter selectedFilter;

  const TrainingUIState({
    this.state = TrainingState.initial,
    this.errorMessage,
    this.isLoading = false,
    this.currentCourse,
    this.modules = const [],
    this.selectedFilter = ModuleFilter.all,
  });

  TrainingUIState copyWith({
    TrainingState? state,
    String? errorMessage,
    bool? isLoading,
    CurrentCourse? currentCourse,
    List<TrainingModule>? modules,
    ModuleFilter? selectedFilter,
  }) {
    return TrainingUIState(
      state: state ?? this.state,
      errorMessage: errorMessage,
      isLoading: isLoading ?? this.isLoading,
      currentCourse: currentCourse ?? this.currentCourse,
      modules: modules ?? this.modules,
      selectedFilter: selectedFilter ?? this.selectedFilter,
    );
  }

  /// Filtered modules based on the active filter chip.
  List<TrainingModule> get filteredModules {
    switch (selectedFilter) {
      case ModuleFilter.inProgress:
        return modules
            .where((m) => m.status == ModuleStatus.inProgress)
            .toList();
      case ModuleFilter.downloaded:
        return modules.where((m) => m.isDownloaded).toList();
      case ModuleFilter.all:
        return modules;
    }
  }

  /// All available filter options.
  List<ModuleFilter> get filters => ModuleFilter.values;

  /// Whether there is an active course to show.
  bool get hasCurrentCourse => currentCourse != null;
}

/// Training Notifier
class TrainingNotifier extends StateNotifier<TrainingUIState> {
  TrainingNotifier() : super(const TrainingUIState());

  /// Load training data (courses + modules) from storage / API.
  Future<void> loadTrainingData() async {
    state = state.copyWith(
      state: TrainingState.loading,
      isLoading: true,
      errorMessage: null,
    );

    try {
      // TODO: Replace with actual API call
      await Future.delayed(const Duration(milliseconds: 300));

      final currentCourse = const CurrentCourse(
        id: 'course_001',
        title: 'Mentorship Basics',
        lessonTitle: 'Lesson 3: Active Listening Techniques',
        progress: 0.6,
        moduleId: 'module_002',
      );

      final modules = const [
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

      state = state.copyWith(
        state: TrainingState.loaded,
        isLoading: false,
        currentCourse: currentCourse,
        modules: modules,
      );
    } catch (e) {
      state = state.copyWith(
        errorMessage: 'Failed to load training data',
        state: TrainingState.error,
        isLoading: false,
      );
    }
  }

  /// Change the active module filter.
  void setFilter(ModuleFilter filter) {
    if (state.selectedFilter == filter) return;
    state = state.copyWith(selectedFilter: filter);
  }

  /// Set filter by index (for chip bar convenience).
  void setFilterByIndex(int index) {
    if (index >= 0 && index < ModuleFilter.values.length) {
      setFilter(ModuleFilter.values[index]);
    }
  }

  /// Resume / open the current course.
  void resumeCurrentCourse() {
    if (state.currentCourse == null) return;
    // TODO: Navigate to lesson player
    debugPrint('Resume course: ${state.currentCourse!.title}');
  }

  /// Open a specific module (if accessible).
  void openModule(TrainingModule module) {
    if (!module.status.isAccessible) return;
    // TODO: Navigate to module detail
    debugPrint('Open module: ${module.title}');
  }

  /// Toggle the downloaded state for a module (offline sync).
  Future<void> toggleDownload(TrainingModule module) async {
    final index = state.modules.indexWhere((m) => m.id == module.id);
    if (index == -1) return;

    // Optimistic update
    final updatedModules = List<TrainingModule>.from(state.modules);
    updatedModules[index] =
        module.copyWith(isDownloaded: !module.isDownloaded);
    state = state.copyWith(modules: updatedModules);

    try {
      // TODO: Perform actual download / remove
      await Future.delayed(const Duration(milliseconds: 500));
    } catch (e) {
      // Rollback
      final revertedModules = List<TrainingModule>.from(state.modules);
      revertedModules[index] = module;
      state = state.copyWith(
        modules: revertedModules,
        errorMessage: 'Download failed',
      );
    }
  }

  /// Clear error message
  void clearError() {
    if (state.errorMessage != null) {
      state = state.copyWith(errorMessage: null);
    }
  }
}

/// Training Provider
final trainingProvider =
    StateNotifierProvider<TrainingNotifier, TrainingUIState>((ref) {
  return TrainingNotifier();
});
