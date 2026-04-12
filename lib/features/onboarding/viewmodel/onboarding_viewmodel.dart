import 'package:flutter/foundation.dart';

import '../../../services/storage_service.dart';
import '../model/onboarding_item.dart';

/// Onboarding ViewModel
///
/// Manages UI state and user interactions for the onboarding flow.
class OnboardingViewModel extends ChangeNotifier {

  OnboardingViewModel(this._storageService);
  final StorageService _storageService;

  // ============================================
  // STATE
  // ============================================

  int _currentPage = 0;
  bool _isLoading = false;
  List<OnboardingItem> _items = [];

  // ============================================
  // GETTERS
  // ============================================

  /// Current page index
  int get currentPage => _currentPage;

  /// Loading state
  bool get isLoading => _isLoading;

  /// Onboarding items
  List<OnboardingItem> get items => _items;

  /// Check if on last page
  bool get isLastPage => _currentPage >= _items.length - 1;

  /// Check if on first page
  bool get isFirstPage => _currentPage == 0;

  /// Get progress as fraction (0.0 - 1.0)
  double get progress =>
      _items.isEmpty ? 0 : (_currentPage + 1) / _items.length;

  // ============================================
  // INITIALIZATION
  // ============================================

  /// Initialize onboarding items
  void initialize() {
    _items = const [
      OnboardingItem(
        id: '1',
        title: 'Empowering Girls',
        description:
            'Empowering girls through education and global mentorship.',
        imagePath: 'assets/images/onboarding1.png',
      ),
      OnboardingItem(
        id: '2',
        title: 'Global Mentorship',
        description: 'Connect with mentors worldwide to achieve your goals.',
        imagePath: 'assets/images/onboarding2.png',
      ),
      OnboardingItem(
        id: '3',
        title: 'Achieve Your Dreams',
        description: 'Unlock your potential and achieve your dreams.',
        imagePath: 'assets/images/onboarding3.png',
      ),
    ];
    notifyListeners();
  }

  // ============================================
  // ACTIONS
  // ============================================

  /// Go to next page
  void nextPage() {
    if (!isLastPage) {
      _currentPage++;
      notifyListeners();
    }
  }

  /// Go to previous page
  void previousPage() {
    if (!isFirstPage) {
      _currentPage--;
      notifyListeners();
    }
  }

  /// Go to specific page
  void goToPage(int page) {
    if (page >= 0 && page < _items.length) {
      _currentPage = page;
      notifyListeners();
    }
  }

  /// Skip onboarding
  Future<void> skip() async {
    _isLoading = true;
    notifyListeners();

    await _storageService.setOnboardingComplete();
    await Future.delayed(const Duration(milliseconds: 300));

    _isLoading = false;
    notifyListeners();
  }

  /// Complete onboarding
  Future<void> complete() async {
    _isLoading = true;
    notifyListeners();

    await _storageService.setOnboardingComplete();
    await Future.delayed(const Duration(milliseconds: 300));

    _isLoading = false;
    notifyListeners();
  }

  // ============================================
  // CLEANUP
  // ============================================

}
