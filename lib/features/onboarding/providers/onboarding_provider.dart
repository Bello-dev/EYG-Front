import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/service_locator.dart';
import '../../../services/storage_service.dart';
import '../model/onboarding_item.dart';

/// Onboarding state managed by Riverpod
class OnboardingState {
  const OnboardingState({
    this.currentPage = 0,
    this.isLoading = false,
    this.items = const [],
  });
  final int currentPage;
  final bool isLoading;
  final List<OnboardingItem> items;

  bool get isLastPage => currentPage >= items.length - 1;
  bool get isFirstPage => currentPage == 0;
  double get progress => items.isEmpty ? 0 : (currentPage + 1) / items.length;

  OnboardingState copyWith({
    int? currentPage,
    bool? isLoading,
    List<OnboardingItem>? items,
  }) => OnboardingState(
    currentPage: currentPage ?? this.currentPage,
    isLoading: isLoading ?? this.isLoading,
    items: items ?? this.items,
  );
}

/// Onboarding Notifier (Riverpod replacement for ChangeNotifier)
class OnboardingNotifier extends StateNotifier<OnboardingState> {
  OnboardingNotifier(this._storageService) : super(const OnboardingState());
  final StorageService _storageService;

  /// Initialize onboarding items
  void initialize() {
    state = state.copyWith(
      items: const [
        OnboardingItem(
          id: '1',
          title: 'onboarding.slide1_title',
          description: 'onboarding.slide1_description',
          imagePath: 'assets/images/onboarding1.png',
        ),
        OnboardingItem(
          id: '2',
          title: 'onboarding.slide2_title',
          description: 'onboarding.slide2_description',
          imagePath: 'assets/images/onboarding2.png',
        ),
        OnboardingItem(
          id: '3',
          title: 'onboarding.slide3_title',
          description: 'onboarding.slide3_description',
          imagePath: 'assets/images/onboarding3.png',
        ),
      ],
    );
  }

  /// Go to next page
  void nextPage() {
    if (!state.isLastPage) {
      state = state.copyWith(currentPage: state.currentPage + 1);
    }
  }

  /// Go to previous page
  void previousPage() {
    if (!state.isFirstPage) {
      state = state.copyWith(currentPage: state.currentPage - 1);
    }
  }

  /// Go to specific page
  void goToPage(int page) {
    if (page >= 0 && page < state.items.length) {
      state = state.copyWith(currentPage: page);
    }
  }

  /// Skip onboarding
  Future<void> skip() async {
    state = state.copyWith(isLoading: true);
    await _storageService.setOnboardingComplete();
    await Future.delayed(const Duration(milliseconds: 300));
    state = state.copyWith(isLoading: false);
  }

  /// Complete onboarding
  Future<void> complete() async {
    state = state.copyWith(isLoading: true);
    await _storageService.setOnboardingComplete();
    await Future.delayed(const Duration(milliseconds: 300));
    state = state.copyWith(isLoading: false);
  }
}

/// Onboarding provider
final onboardingProvider =
    StateNotifierProvider<OnboardingNotifier, OnboardingState>(
      (ref) =>
          OnboardingNotifier(ref.read(storageServiceProvider))..initialize(),
    );
