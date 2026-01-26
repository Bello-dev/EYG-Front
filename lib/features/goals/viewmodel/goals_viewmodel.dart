import 'package:flutter/foundation.dart';

import '../model/goal_model.dart';

/// Goals ViewModel
///
/// Manages goal-related state and interactions.
class GoalsViewModel extends ChangeNotifier {
  // ============================================
  // STATE
  // ============================================

  bool _isLoading = false;
  String? _errorMessage;
  List<GoalModel> _goals = [];
  GoalModel? _selectedGoal;
  GoalCategory? _filterCategory;
  GoalStatus? _filterStatus;

  // ============================================
  // GETTERS
  // ============================================

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<GoalModel> get goals => _filteredGoals;
  GoalModel? get selectedGoal => _selectedGoal;
  GoalCategory? get filterCategory => _filterCategory;
  GoalStatus? get filterStatus => _filterStatus;

  List<GoalModel> get _filteredGoals {
    var result = _goals;
    if (_filterCategory != null) {
      result = result.where((g) => g.category == _filterCategory).toList();
    }
    if (_filterStatus != null) {
      result = result.where((g) => g.status == _filterStatus).toList();
    }
    return result;
  }

  List<GoalModel> get activeGoals =>
      _goals.where((g) => g.status == GoalStatus.active).toList();

  List<GoalModel> get completedGoals =>
      _goals.where((g) => g.status == GoalStatus.completed).toList();

  int get totalProgress {
    if (_goals.isEmpty) return 0;
    return (_goals.fold<int>(0, (sum, g) => sum + g.progress) / _goals.length).round();
  }

  // ============================================
  // FILTER ACTIONS
  // ============================================

  void setFilterCategory(GoalCategory? category) {
    _filterCategory = category;
    notifyListeners();
  }

  void setFilterStatus(GoalStatus? status) {
    _filterStatus = status;
    notifyListeners();
  }

  void clearFilters() {
    _filterCategory = null;
    _filterStatus = null;
    notifyListeners();
  }

  // ============================================
  // GOAL ACTIONS
  // ============================================

  Future<void> loadGoals() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // TODO: Fetch from repository
      await Future.delayed(const Duration(seconds: 1));
      _goals = [];
    } catch (e) {
      _errorMessage = 'Failed to load goals';
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> createGoal(GoalModel goal) async {
    _isLoading = true;
    notifyListeners();

    try {
      // TODO: Create via repository
      await Future.delayed(const Duration(milliseconds: 500));
      _goals.add(goal);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to create goal';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateGoal(GoalModel goal) async {
    try {
      // TODO: Update via repository
      await Future.delayed(const Duration(milliseconds: 500));
      final index = _goals.indexWhere((g) => g.id == goal.id);
      if (index != -1) {
        _goals[index] = goal;
        notifyListeners();
      }
      return true;
    } catch (e) {
      _errorMessage = 'Failed to update goal';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteGoal(String goalId) async {
    try {
      // TODO: Delete via repository
      await Future.delayed(const Duration(milliseconds: 500));
      _goals.removeWhere((g) => g.id == goalId);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to delete goal';
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateProgress(String goalId, int progress) async {
    try {
      final index = _goals.indexWhere((g) => g.id == goalId);
      if (index != -1) {
        final goal = _goals[index];
        _goals[index] = goal.copyWith(
          progress: progress.clamp(0, 100),
          status: progress >= 100 ? GoalStatus.completed : goal.status,
          completedAt: progress >= 100 ? DateTime.now() : null,
        );
        notifyListeners();
      }
      return true;
    } catch (e) {
      return false;
    }
  }

  void selectGoal(GoalModel goal) {
    _selectedGoal = goal;
    notifyListeners();
  }

  void clearSelectedGoal() {
    _selectedGoal = null;
    notifyListeners();
  }

  @override
  void dispose() {
    super.dispose();
  }
}
