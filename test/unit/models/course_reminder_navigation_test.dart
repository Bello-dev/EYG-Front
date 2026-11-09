import 'package:flutter_test/flutter_test.dart';
import 'package:omundu/core/router/app_router.dart';
import 'package:omundu/features/notifications/utils/notification_navigation.dart';

void main() {
  test('push-only course reminders open the course without an inbox entry', () {
    const id = '21c06ee2-959a-47b0-a514-160bbd86bdee';
    expect(
      NotificationNavigation.courseReminderPushRoute({
        'type': 'COURSE_REMINDER',
        'reference_id': id,
      }),
      RoutePaths.courseDetailPath(id),
    );
    expect(
      NotificationNavigation.courseReminderPushRoute({
        'type': 'COURSE_REMINDER',
        'reference_id': '../notifications',
      }),
      RoutePaths.courses,
    );
    expect(
      NotificationNavigation.courseReminderPushRoute({'type': 'RISK_ALERT'}),
      isNull,
    );
  });
}
