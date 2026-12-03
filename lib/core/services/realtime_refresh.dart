import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/admin/provider/admin_provider.dart';
import '../../features/home/providers/home_provider.dart';
import '../../features/home/widgets/weekly_guide_card.dart';
import '../../features/hq/view/hq_risks_view.dart';
import '../../features/mentorship/providers/mentorship_provider.dart';
import '../../features/notifications/providers/notification_provider.dart';
import '../../features/reporting/providers/reporting_provider.dart';
import '../../features/supervision/supervision_providers.dart';
import '../../features/trainning/providers/training_provider.dart';
import '../di/current_user_provider.dart';
import '../di/service_locator.dart';
import 'application_realtime.dart';

/// Refresh data, never recreate form controllers or clear offline queues.
final realtimeRefreshProvider = Provider<void>((ref) {
  final service = ref.watch(applicationRealtimeProvider);
  final auth = ref.watch(authStateProvider);
  if (auth != AppAuthState.authenticated) {
    service.stop();
    return;
  }
  final pending = <String>{};
  Timer? timer;
  var disposed = false;
  var refreshing = false;

  Future<void> flush() async {
    if (disposed || refreshing || pending.isEmpty) return;
    refreshing = true;
    final topics = Set<String>.of(pending);
    pending.clear();
    try {
      final all = topics.contains('all');
      if (all || topics.contains('profile')) {
        ref.invalidate(currentUserProvider);
      }
      if (all || topics.contains('notifications')) {
        ref.invalidate(weeklyGuidesProvider);
        if (ref.exists(notificationProvider)) {
          final notifier = ref.read(notificationProvider.notifier);
          await notifier.loadNotifications(silent: true);
          if (disposed) return;
          await notifier.loadUnreadCount();
        }
      }
      if (disposed) return;
      if (all || topics.any({'catalog', 'progress', 'certificates'}.contains)) {
        if (ref.exists(trainingProvider)) {
          final notifier = ref.read(trainingProvider.notifier);
          final courseId = ref.read(trainingProvider).selectedCourse?.id;
          await notifier.loadCourses(silent: true);
          if (disposed) return;
          if (courseId != null &&
              ref.read(trainingProvider).selectedCourse?.id == courseId) {
            await notifier.loadCourseDetail(courseId, silent: true);
          }
          if (disposed) return;
          await notifier.loadCertificates();
        }
        if (disposed) return;
        ref
          ..invalidate(adminCoursesProvider)
          ..invalidate(adminCertificatesProvider)
          ..invalidate(adminDailyQuotesProvider);
      }
      if (all || topics.contains('mentorship')) {
        if (ref.exists(mentorshipProvider)) {
          await ref.read(mentorshipProvider.notifier).loadMentees();
        }
        if (disposed) return;
        ref
          ..invalidate(adminMentorsProvider)
          ..invalidate(adminMenteesProvider)
          ..invalidate(mentorMenteesProvider)
          ..invalidate(mentorProgressProvider);
      }
      if (all || topics.contains('reports')) {
        if (ref.exists(reportingProvider)) {
          await ref.read(reportingProvider.notifier).loadMyReports();
        }
        if (disposed) return;
        ref
          ..invalidate(sectorReportsProvider)
          ..invalidate(adminRisksProvider)
          ..invalidate(adminPendingRisksProvider)
          ..invalidate(hqRisksProvider)
          ..invalidate(adminPerformanceTrendsProvider)
          ..invalidate(adminSessionAnalyticsProvider);
      }
      if (all || topics.contains('profile')) {
        ref
          ..invalidate(adminUsersProvider)
          ..invalidate(adminUserCitiesProvider);
      }
      if (ref.exists(homeDashboardProvider)) {
        await ref.read(homeDashboardProvider.notifier).refresh();
      }
      if (disposed) return;
      ref
        ..invalidate(weekOverviewProvider)
        ..invalidate(hqV2AnalyticsProvider)
        ..invalidate(adminAnalyticsProvider);
    } on Object {
      // Repository errors must never interrupt a local/offline user action.
    } finally {
      refreshing = false;
      if (!disposed && pending.isNotEmpty) {
        timer = Timer(const Duration(seconds: 1), () {
          timer = null;
          unawaited(flush());
        });
      }
    }
  }

  final subscription = service.events.listen((event) {
    if (ref.read(authStateProvider) != AppAuthState.authenticated) return;
    if (event['type'] == 'ready') pending.add('all');
    if (event['type'] == 'changed') {
      pending.addAll((event['topics'] as List).cast<String>());
    }
    if (pending.isNotEmpty && !refreshing) {
      timer ??= Timer(const Duration(seconds: 1), () {
        timer = null;
        unawaited(flush());
      });
    }
  });
  service.start();
  ref.onDispose(() {
    disposed = true;
    timer?.cancel();
    unawaited(subscription.cancel());
    service.stop();
  });
});
