/// Admin dashboard providers using Riverpod
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/service_locator.dart';
import '../../../repositories/admin_repository.dart';
import '../../auth/model/user_model.dart';
import '../model/admin_models.dart';

// ===================================================================
// Repository Provider
// ===================================================================

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return AdminRepository(apiClient.dio);
});

// ===================================================================
// Week Overview
// ===================================================================

final weekOverviewProvider = FutureProvider.autoDispose<WeekOverviewModel>((
  ref,
) async {
  final repository = ref.watch(adminRepositoryProvider);
  return repository.getWeekOverview();
});

// ===================================================================
// Mentors List & Stats
// ===================================================================

final adminMentorsProvider = FutureProvider.autoDispose<List<MentorStatsModel>>(
  (ref) async {
    final repository = ref.watch(adminRepositoryProvider);
    return repository.getMentorsStats();
  },
);

final adminMentorDetailProvider = FutureProvider.autoDispose
    .family<MentorStatsModel, String>((ref, mentorId) async {
      final repository = ref.watch(adminRepositoryProvider);
      return repository.getMentorDetail(mentorId);
    });

// ===================================================================
// Mentees List & Stats
// ===================================================================

final adminMenteesProvider = FutureProvider.autoDispose<List<MenteeStatsModel>>(
  (ref) async {
    final repository = ref.watch(adminRepositoryProvider);
    return repository.getMenteesStats();
  },
);

// ===================================================================
// Risk Flags Board
// ===================================================================

final adminRisksProvider = FutureProvider.autoDispose<List<RiskFlagModel>>((
  ref,
) async {
  final repository = ref.watch(adminRepositoryProvider);
  return repository.getRiskFlags();
});

final adminPendingRisksProvider =
    FutureProvider.autoDispose<List<RiskFlagModel>>((ref) async {
      final repository = ref.watch(adminRepositoryProvider);
      final allRisks = await repository.getRiskFlags();
      return allRisks.where((r) => r.isPending).toList();
    });

// ===================================================================
// Performance Trends
// ===================================================================

final adminPerformanceTrendsProvider =
    FutureProvider.autoDispose<PerformanceTrendModel>((ref) async {
      final repository = ref.watch(adminRepositoryProvider);
      return repository.getPerformanceTrends();
    });

// ===================================================================
// Session Analytics
// ===================================================================

final adminSessionAnalyticsProvider =
    FutureProvider.autoDispose<SessionAnalyticsModel>((ref) async {
      final repository = ref.watch(adminRepositoryProvider);
      return repository.getSessionAnalytics();
    });

final adminAnalyticsProvider = FutureProvider.autoDispose<AdminAnalyticsModel>((
  ref,
) async {
  final repository = ref.watch(adminRepositoryProvider);
  return repository.getAnalytics();
});

final hqV2AnalyticsProvider = FutureProvider.autoDispose<Map<String, dynamic>>((
  ref,
) async {
  final repository = ref.watch(adminRepositoryProvider);
  return repository.getHqV2Analytics();
});

final mentorRankingProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, String>((ref, period) async {
      final repository = ref.watch(adminRepositoryProvider);
      return repository.getMentorRanking(period);
    });

typedef AdminUsersQuery = ({
  String search,
  UserRole? role,
  String? status,
  bool? offlineManaged,
  String? city,
});
typedef AdminCoursesQuery = ({String search, String? status});

final adminUserCitiesProvider = FutureProvider.autoDispose<List<String>>((
  ref,
) async {
  final repository = ref.watch(adminRepositoryProvider);
  return repository.getAdminUserCities();
});

final adminUsersProvider = FutureProvider.autoDispose
    .family<List<AdminUserModel>, AdminUsersQuery>((ref, query) async {
      final repository = ref.watch(adminRepositoryProvider);
      return repository.getAdminUsers(
        search: query.search,
        role: query.role,
        status: query.status,
        offlineManaged: query.offlineManaged,
        city: query.city,
      );
    });

final adminCoursesProvider = FutureProvider.autoDispose
    .family<List<AdminCourseModel>, AdminCoursesQuery>((ref, query) async {
      final repository = ref.watch(adminRepositoryProvider);
      return repository.getAdminCourses(
        search: query.search,
        status: query.status,
      );
    });

final adminCourseDetailProvider = FutureProvider.autoDispose
    .family<AdminCourseModel, String>((ref, courseId) async {
      final repository = ref.watch(adminRepositoryProvider);
      return repository.getAdminCourse(courseId);
    });

final adminDailyQuotesProvider =
    FutureProvider.autoDispose<List<AdminDailyQuoteModel>>((ref) async {
      final repository = ref.watch(adminRepositoryProvider);
      return repository.getDailyQuotes();
    });

final createAdminDailyQuoteProvider = FutureProvider.autoDispose
    .family<
      void,
      ({
        String textContentEn,
        String textContentFr,
        String author,
        String stepUpToken,
      })
    >((ref, params) async {
      final repository = ref.watch(adminRepositoryProvider);
      await repository.createDailyQuote(
        textContentEn: params.textContentEn,
        textContentFr: params.textContentFr,
        author: params.author,
        stepUpToken: params.stepUpToken,
      );
      ref.invalidate(adminDailyQuotesProvider);
    });

final updateAdminDailyQuoteStatusProvider = FutureProvider.autoDispose
    .family<void, ({String quoteId, bool isActive, String stepUpToken})>((
      ref,
      params,
    ) async {
      final repository = ref.watch(adminRepositoryProvider);
      await repository.updateDailyQuote(
        params.quoteId,
        isActive: params.isActive,
        stepUpToken: params.stepUpToken,
      );
      ref.invalidate(adminDailyQuotesProvider);
    });

final deleteAdminDailyQuoteProvider = FutureProvider.autoDispose
    .family<void, ({String quoteId, String stepUpToken})>((ref, params) async {
      final repository = ref.watch(adminRepositoryProvider);
      await repository.deleteDailyQuote(
        params.quoteId,
        stepUpToken: params.stepUpToken,
      );
      ref.invalidate(adminDailyQuotesProvider);
    });

// ===================================================================
// Risk Resolution Actions
// ===================================================================

final resolveRiskProvider = FutureProvider.autoDispose
    .family<void, (String riskId, String action)>((ref, params) async {
      final (riskId, action) = params;
      final repository = ref.watch(adminRepositoryProvider);

      switch (action) {
        case 'follow_up':
          await repository.markRiskNeedsFollowUp(riskId);
          break;
        case 'intervention_started':
          await repository.markRiskInterventionStarted(riskId);
          break;
        case 'resolved':
          await repository.markRiskResolved(riskId);
          break;
        default:
          throw ArgumentError('Unknown action: $action');
      }

      // Refresh risks list after action
      ref
        ..invalidate(adminRisksProvider)
        ..invalidate(adminPendingRisksProvider);
    });

typedef AdminCertificatesQuery = ({
  String search,
  String? issuanceSource,
  String? courseId,
  String? dateFrom,
  String? dateTo,
});

final adminCertificatesProvider = FutureProvider.autoDispose
    .family<List<AdminIssuedCertificateModel>, AdminCertificatesQuery>((
      ref,
      query,
    ) async {
      final repository = ref.watch(adminRepositoryProvider);
      return repository.getAdminCertificates(
        search: query.search,
        issuanceSource: query.issuanceSource,
        courseId: query.courseId,
        dateFrom: query.dateFrom,
        dateTo: query.dateTo,
      );
    });
