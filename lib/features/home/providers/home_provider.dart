import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/service_locator.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/network/api_exceptions.dart';
import '../../mentorship/model/mentor_status_model.dart';

/// Home dashboard state (quote, mentor status, notifications).
class HomeState {
  const HomeState({
    this.isLoading = false,
    this.errorMessage,
    this.quoteOfTheDay,
    this.quoteAuthor,
    this.mentorStatus,
    this.unreadNotificationsCount = 0,
  });

  final bool isLoading;
  final String? errorMessage;
  final String? quoteOfTheDay;
  final String? quoteAuthor;
  final MentorStatusModel? mentorStatus;
  final int unreadNotificationsCount;

  HomeState copyWith({
    bool? isLoading,
    String? errorMessage,
    String? quoteOfTheDay,
    String? quoteAuthor,
    MentorStatusModel? mentorStatus,
    int? unreadNotificationsCount,
  }) => HomeState(
    isLoading: isLoading ?? this.isLoading,
    errorMessage: errorMessage,
    quoteOfTheDay: quoteOfTheDay ?? this.quoteOfTheDay,
    quoteAuthor: quoteAuthor ?? this.quoteAuthor,
    mentorStatus: mentorStatus ?? this.mentorStatus,
    unreadNotificationsCount:
        unreadNotificationsCount ?? this.unreadNotificationsCount,
  );
}

class HomeNotifier extends StateNotifier<HomeState> {
  HomeNotifier(this._ref) : super(const HomeState());
  final Ref _ref;

  Future<void> loadDashboard() async {
    state = state.copyWith(isLoading: true);

    try {
      final coreRepo = _ref.read(coreRepositoryProvider);
      final mentorRepo = _ref.read(mentorRepositoryProvider);
      final notificationRepo = _ref.read(notificationRepositoryProvider);

      final quote = await coreRepo.getQuoteOfDay();
      final mentorStatus = await mentorRepo.getMentorStatus();
      final unreadCount = await notificationRepo.getUnreadCount();

      state = state.copyWith(
        isLoading: false,
        quoteOfTheDay: quote.text,
        quoteAuthor: quote.author,
        mentorStatus: mentorStatus,
        unreadNotificationsCount: unreadCount,
      );
    } on ApiException catch (e) {
      AppLogger.e('Home dashboard load failed', e);
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    } catch (e) {
      AppLogger.e('Home dashboard load failed', e);
      state = state.copyWith(
        isLoading: false,
        errorMessage: tr('home.dashboard_error'),
      );
    }
  }

  Future<void> refresh() => loadDashboard();
}

final homeDashboardProvider = StateNotifierProvider<HomeNotifier, HomeState>(
  HomeNotifier.new,
);
