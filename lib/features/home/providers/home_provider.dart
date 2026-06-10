import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Home State
class HomeState {

  const HomeState({
    this.isLoading = false,
    this.errorMessage,
    this.selectedTabIndex = 0,
    this.upcomingSessionsCount = 0,
    this.completedGoalsCount = 0,
    this.unreadNotificationsCount = 0,
    this.quoteOfTheDay,
  });
  final bool isLoading;
  final String? errorMessage;
  final int selectedTabIndex;
  final int upcomingSessionsCount;
  final int completedGoalsCount;
  final int unreadNotificationsCount;
  final String? quoteOfTheDay;

  HomeState copyWith({
    bool? isLoading,
    String? errorMessage,
    int? selectedTabIndex,
    int? upcomingSessionsCount,
    int? completedGoalsCount,
    int? unreadNotificationsCount,
    String? quoteOfTheDay,
  }) => HomeState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      selectedTabIndex: selectedTabIndex ?? this.selectedTabIndex,
      upcomingSessionsCount:
          upcomingSessionsCount ?? this.upcomingSessionsCount,
      completedGoalsCount: completedGoalsCount ?? this.completedGoalsCount,
      unreadNotificationsCount:
          unreadNotificationsCount ?? this.unreadNotificationsCount,
      quoteOfTheDay: quoteOfTheDay ?? this.quoteOfTheDay,
    );
}

/// Home Notifier (Riverpod)
class HomeNotifier extends StateNotifier<HomeState> {
  HomeNotifier() : super(const HomeState());

  void setSelectedTab(int index) {
    if (state.selectedTabIndex != index) {
      state = state.copyWith(selectedTabIndex: index);
    }
  }

  Future<void> loadDashboard() async {
    state = state.copyWith(isLoading: true);

    try {
      // TODO: Fetch dashboard data from repositories
      await Future.delayed(const Duration(seconds: 1));

      state = state.copyWith(
        isLoading: false,
        upcomingSessionsCount: 2,
        completedGoalsCount: 5,
        unreadNotificationsCount: 3,
        quoteOfTheDay: tr('home.quote_of_the_day'),
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: tr('home.dashboard_error'),
      );
    }
  }

  Future<void> refresh() async => loadDashboard();
}

/// Home provider
final homeProvider = StateNotifierProvider<HomeNotifier, HomeState>((ref) => HomeNotifier());
