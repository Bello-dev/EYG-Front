import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../model/onboarding_item.dart';

/// Onboarding state managed by Riverpod
class OnboardingState {
  final int currentPage;
  final bool isLoading;
  final List<OnboardingItem> items;

  const OnboardingState({
    this.currentPage = 0,
    this.isLoading = false,
    this.items = const [],
  });

  bool get isLastPage => currentPage >= items.length - 1;
  bool get isFirstPage => currentPage == 0;
  double get progress => items.isEmpty ? 0 : (currentPage + 1) / items.length;

  OnboardingState copyWith({
    int? currentPage,
    bool? isLoading,
    List<OnboardingItem>? items,
  }) {
    return OnboardingState(
      currentPage: currentPage ?? this.currentPage,
      isLoading: isLoading ?? this.isLoading,
      items: items ?? this.items,
    );
  }
}

/// Onboarding Notifier (Riverpod replacement for ChangeNotifier)
class OnboardingNotifier extends StateNotifier<OnboardingState> {
  OnboardingNotifier() : super(const OnboardingState());

  /// Initialize onboarding items
  void initialize() {
    state = state.copyWith(
      items: const [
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
    await Future.delayed(const Duration(milliseconds: 300));
    state = state.copyWith(isLoading: false);
  }

  /// Complete onboarding
  Future<void> complete() async {
    state = state.copyWith(isLoading: true);
    await Future.delayed(const Duration(milliseconds: 300));
    state = state.copyWith(isLoading: false);
  }
}

/// Onboarding provider
final onboardingProvider =
    StateNotifierProvider<OnboardingNotifier, OnboardingState>((ref) {
  return OnboardingNotifier()..initialize();
});
