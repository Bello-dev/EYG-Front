import '../../../core/auth/access_control.dart';
import '../../../core/router/app_router.dart';
import '../../auth/model/user_model.dart';
import '../model/notification_model.dart';

/// Resolved in-app action for a notification (label + route).
class NotificationAction {
  const NotificationAction({
    required this.labelKey,
    required this.route,
    required this.icon,
  });

  final String labelKey;
  final String route;
  final NotificationActionIcon icon;
}

enum NotificationActionIcon {
  course,
  mentee,
  event,
  shop,
  report,
  risk,
  admin,
  home,
}

/// Maps backend notification types to contextual navigation targets.
abstract final class NotificationNavigation {
  static String? courseReminderPushRoute(Map<String, dynamic> data) {
    if ('${data['type'] ?? ''}'.toUpperCase() != 'COURSE_REMINDER') return null;
    final reference = '${data['reference_id'] ?? data['referenceId'] ?? ''}';
    final validId = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    ).hasMatch(reference);
    return validId
        ? RoutePaths.courseDetailPath(reference)
        : RoutePaths.courses;
  }

  static NotificationAction? resolve(
    NotificationModel notification, {
    UserModel? user,
  }) {
    final refId = notification.referenceId;
    if (refId == null || refId.isEmpty) return null;

    final type = notification.backendType.toUpperCase();

    switch (type) {
      case 'COURSE_STARTED':
      case 'MODULE_COMPLETED':
      case 'QUIZ_PASSED':
      case 'QUIZ_FAILED':
      case 'COURSE_COMPLETED':
      case 'CERTIFICATION':
      case 'COURSE_REMINDER':
        return NotificationAction(
          labelKey: _courseLabelKey(type),
          route: RoutePaths.courseDetailPath(refId),
          icon: NotificationActionIcon.course,
        );
      case 'NEW_USER':
        if (user != null && AccessControl.hasAdminWorkspace(user)) {
          return const NotificationAction(
            labelKey: 'notifications.action_view_member',
            route: RoutePaths.hqUsers,
            icon: NotificationActionIcon.admin,
          );
        }
        return null;
      case 'MENTEE_ADDED':
      case 'CLAIM_ACCOUNT':
        if (user != null && AccessControl.hasMentorWorkspace(user)) {
          return NotificationAction(
            labelKey: 'notifications.action_view_mentee',
            route: RoutePaths.menteeDetailPath(refId),
            icon: NotificationActionIcon.mentee,
          );
        }
        if (user != null && AccessControl.hasAdminWorkspace(user)) {
          return NotificationAction(
            labelKey: 'notifications.action_view_mentee',
            route: RoutePaths.menteeDetailPath(refId),
            icon: NotificationActionIcon.mentee,
          );
        }
        return null;
      case 'EVENT_REGISTRATION':
        return NotificationAction(
          labelKey: 'notifications.action_view_event',
          route: RoutePaths.eventDetailPath(refId),
          icon: NotificationActionIcon.event,
        );
      case 'SHOP_PURCHASE':
        return const NotificationAction(
          labelKey: 'notifications.action_view_shop',
          route: RoutePaths.shop,
          icon: NotificationActionIcon.shop,
        );
      case 'RISK_ALERT':
      case 'RISK_RESOLVED':
        if (user != null && AccessControl.hasAdminWorkspace(user)) {
          return const NotificationAction(
            labelKey: 'notifications.action_view_risks',
            route: RoutePaths.hqRisks,
            icon: NotificationActionIcon.risk,
          );
        }
        if (user != null && AccessControl.hasSupervisorWorkspace(user)) {
          return const NotificationAction(
            labelKey: 'notifications.action_view_risks',
            route: RoutePaths.risks,
            icon: NotificationActionIcon.risk,
          );
        }
        if (user != null && AccessControl.hasMentorWorkspace(user)) {
          return const NotificationAction(
            labelKey: 'notifications.action_view_risks',
            route: '${RoutePaths.home}?tab=mentees',
            icon: NotificationActionIcon.risk,
          );
        }
        return null;
      case 'NEW_REPORT':
      case 'REPORT_APPROVED':
      case 'REPORT_REJECTED':
      case 'REPORT_MENTION':
      case 'REPORT_FLAGGED':
        if (user != null && AccessControl.hasSupervisorWorkspace(user)) {
          return NotificationAction(
            labelKey: 'notifications.action_open_report',
            route: RoutePaths.reviewReportPath(refId),
            icon: NotificationActionIcon.report,
          );
        }
        if (user != null && AccessControl.hasMentorWorkspace(user)) {
          return NotificationAction(
            labelKey: 'notifications.action_open_report',
            route: RoutePaths.reportDetailPath(refId),
            icon: NotificationActionIcon.report,
          );
        }
        return null;
      case 'WEEKLY_GUIDE':
      case 'NEW_QUOTE':
        return const NotificationAction(
          labelKey: 'notifications.action_view_home',
          route: RoutePaths.home,
          icon: NotificationActionIcon.home,
        );
      default:
        return null;
    }
  }

  static String _courseLabelKey(String type) {
    switch (type) {
      case 'COURSE_STARTED':
        return 'notifications.action_start_course';
      case 'MODULE_COMPLETED':
      case 'QUIZ_FAILED':
      case 'COURSE_REMINDER':
        return 'notifications.action_continue_course';
      case 'QUIZ_PASSED':
      case 'COURSE_COMPLETED':
      case 'CERTIFICATION':
        return 'notifications.action_view_course';
      default:
        return 'notifications.action_open_course';
    }
  }
}
