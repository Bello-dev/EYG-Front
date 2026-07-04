import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/service_locator.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/models/core_models.dart';
import '../../../core/network/api_exceptions.dart';
import '../../mentorship/model/mentor_status_model.dart';

/// Home dashboard state (quote, mentor status, notifications).
class HomeState {
  const HomeState({
    this.isLoading = false,
    this.errorMessage,
    this.quotes = const [],
    this.currentQuoteIndex = 0,
    this.quoteRotationIntervalSeconds = HomeNotifier.quoteRotationSeconds,
    this.mentorStatus,
    this.unreadNotificationsCount = 0,
  });

  final bool isLoading;
  final String? errorMessage;
  final List<QuoteModel> quotes;
  final int currentQuoteIndex;
  final int quoteRotationIntervalSeconds;
  final MentorStatusModel? mentorStatus;
  final int unreadNotificationsCount;

  HomeState copyWith({
    bool? isLoading,
    String? errorMessage,
    List<QuoteModel>? quotes,
    int? currentQuoteIndex,
    int? quoteRotationIntervalSeconds,
    MentorStatusModel? mentorStatus,
    int? unreadNotificationsCount,
  }) => HomeState(
    isLoading: isLoading ?? this.isLoading,
    errorMessage: errorMessage,
    quotes: quotes ?? this.quotes,
    currentQuoteIndex: currentQuoteIndex ?? this.currentQuoteIndex,
    quoteRotationIntervalSeconds:
        quoteRotationIntervalSeconds ?? this.quoteRotationIntervalSeconds,
    mentorStatus: mentorStatus ?? this.mentorStatus,
    unreadNotificationsCount:
        unreadNotificationsCount ?? this.unreadNotificationsCount,
  );

  QuoteModel? get currentQuote => quotes.isEmpty
      ? null
      : quotes[currentQuoteIndex.clamp(0, quotes.length - 1)];
}

class HomeNotifier extends StateNotifier<HomeState> {
  HomeNotifier(this._ref) : super(const HomeState());
  final Ref _ref;
  Timer? _quoteTimer;
  Timer? _quoteResumeTimer;

  /// Client-controlled interval (API may send 60s; ignored for UX).
  static const quoteRotationSeconds = 10;

  Future<void> loadDashboard() async {
    state = state.copyWith(isLoading: true);

    try {
      final coreRepo = _ref.read(coreRepositoryProvider);
      final mentorRepo = _ref.read(mentorRepositoryProvider);
      final notificationRepo = _ref.read(notificationRepositoryProvider);

      final quotesPayload = await coreRepo.getDailyQuotes();
      final mentorStatus = await mentorRepo.getMentorStatus();
      final unreadCount = await notificationRepo.getUnreadCount();

      state = state.copyWith(
        isLoading: false,
        quotes: quotesPayload.quotes,
        currentQuoteIndex: 0,
        quoteRotationIntervalSeconds: quoteRotationSeconds,
        mentorStatus: mentorStatus,
        unreadNotificationsCount: unreadCount,
      );
      _quoteResumeTimer?.cancel();
      _startQuoteRotation();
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

  void showNextQuote() {
    if (state.quotes.length <= 1) return;
    state = state.copyWith(
      currentQuoteIndex: (state.currentQuoteIndex + 1) % state.quotes.length,
    );
    _onManualQuoteNavigation();
  }

  void showPreviousQuote() {
    if (state.quotes.length <= 1) return;
    state = state.copyWith(
      currentQuoteIndex:
          (state.currentQuoteIndex - 1 + state.quotes.length) %
          state.quotes.length,
    );
    _onManualQuoteNavigation();
  }

  void _onManualQuoteNavigation() {
    _quoteTimer?.cancel();
    _quoteTimer = null;
    _scheduleQuoteRotationResume();
  }

  void _scheduleQuoteRotationResume() {
    _quoteResumeTimer?.cancel();
    if (state.quotes.length <= 1) return;
    _quoteResumeTimer = Timer(
      Duration(seconds: state.quoteRotationIntervalSeconds),
      _startQuoteRotation,
    );
  }

  void _startQuoteRotation() {
    _quoteResumeTimer?.cancel();
    _quoteTimer?.cancel();
    if (state.quotes.length <= 1) return;
    _quoteTimer = Timer.periodic(
      Duration(seconds: state.quoteRotationIntervalSeconds),
      (_) {
        if (state.quotes.length <= 1) return;
        state = state.copyWith(
          currentQuoteIndex:
              (state.currentQuoteIndex + 1) % state.quotes.length,
        );
      },
    );
  }

  @override
  void dispose() {
    _quoteTimer?.cancel();
    _quoteResumeTimer?.cancel();
    super.dispose();
  }
}

final homeDashboardProvider = StateNotifierProvider<HomeNotifier, HomeState>(
  HomeNotifier.new,
);
