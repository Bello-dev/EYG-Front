import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/features/notifications/model/notification_model.dart';

void main() {
  final sampleJson = {
    'id': 'notif-1',
    'title': 'New Session',
    'body': 'Your session with Dr. Sarah has been confirmed.',
    'type': 'session',
    'actionUrl': '/sessions/session-123',
    'data': {'sessionId': 'session-123'},
    'isRead': false,
    'createdAt': '2024-06-15T10:30:00.000',
  };

  group('NotificationModel constructor', () {
    test('creates with required fields', () {
      final notification = NotificationModel(
        id: 'n-1',
        title: 'Test',
        body: 'Test body',
        createdAt: DateTime(2024, 6, 15),
      );
      expect(notification.id, 'n-1');
      expect(notification.title, 'Test');
      expect(notification.body, 'Test body');
      expect(notification.type, NotificationType.general);
      expect(notification.actionUrl, isNull);
      expect(notification.data, isNull);
      expect(notification.isRead, isFalse);
    });

    test('creates with all fields', () {
      final notification = NotificationModel(
        id: 'n-2',
        title: 'Goal Completed',
        body: 'You completed your goal!',
        type: NotificationType.goal,
        actionUrl: '/goals/goal-1',
        data: {'goalId': 'goal-1'},
        isRead: true,
        createdAt: DateTime(2024, 6, 15),
      );
      expect(notification.type, NotificationType.goal);
      expect(notification.actionUrl, '/goals/goal-1');
      expect(notification.data, {'goalId': 'goal-1'});
      expect(notification.isRead, isTrue);
    });
  });

  group('NotificationModel.fromJson', () {
    test('parses complete JSON', () {
      final notification = NotificationModel.fromJson(sampleJson);
      expect(notification.id, 'notif-1');
      expect(notification.title, 'New Session');
      expect(notification.body, contains('Dr. Sarah'));
      expect(notification.type, NotificationType.session);
      expect(notification.actionUrl, '/sessions/session-123');
      expect(notification.data, isNotNull);
      expect(notification.isRead, isFalse);
      expect(notification.createdAt, DateTime(2024, 6, 15, 10, 30));
    });

    test('uses defaults for missing optional fields', () {
      final json = {
        'id': 'notif-2',
        'title': 'Simple',
        'body': 'Simple notification',
        'createdAt': '2024-06-15T00:00:00.000',
      };
      final notification = NotificationModel.fromJson(json);
      // Backend default type is SYSTEM when omitted from the payload.
      expect(notification.type, NotificationType.system);
      expect(notification.actionUrl, isNull);
      expect(notification.data, isNull);
      expect(notification.isRead, isFalse);
    });

    test('parses each notification type', () {
      for (final type in NotificationType.values) {
        final json = {...sampleJson, 'type': type.value};
        final notification = NotificationModel.fromJson(json);
        expect(notification.type, type);
      }
    });

    test('unknown type defaults to general', () {
      final json = {...sampleJson, 'type': 'unknown_type'};
      final notification = NotificationModel.fromJson(json);
      expect(notification.type, NotificationType.general);
    });
  });

  group('NotificationModel.toJson', () {
    test('serializes to JSON correctly', () {
      final notification = NotificationModel.fromJson(sampleJson);
      final json = notification.toJson();

      expect(json['id'], 'notif-1');
      expect(json['title'], 'New Session');
      expect(json['type'], 'session');
      expect(json['isRead'], isFalse);
      expect(json['createdAt'], isA<String>());
    });

    test('round-trip serialization preserves data', () {
      final original = NotificationModel.fromJson(sampleJson);
      final json = original.toJson();
      final restored = NotificationModel.fromJson(json);

      expect(restored.id, original.id);
      expect(restored.title, original.title);
      expect(restored.body, original.body);
      expect(restored.type, original.type);
      expect(restored.isRead, original.isRead);
    });
  });

  group('NotificationModel.copyWith', () {
    test('marks notification as read', () {
      final notification = NotificationModel(
        id: 'n-1',
        title: 'Test',
        body: 'Body',
        createdAt: DateTime(2024),
      );
      final read = notification.copyWith(isRead: true);
      expect(read.isRead, isTrue);
      expect(read.id, notification.id);
      expect(read.title, notification.title);
    });

    test('copyWith without args preserves original', () {
      final notification = NotificationModel.fromJson(sampleJson);
      final copy = notification.copyWith();
      expect(copy.id, notification.id);
      expect(copy.isRead, notification.isRead);
    });
  });

  group('NotificationType', () {
    test('has correct number of values', () {
      expect(NotificationType.values.length, 10);
    });

    test('each type has a string value', () {
      expect(NotificationType.general.value, 'general');
      expect(NotificationType.session.value, 'session');
      expect(NotificationType.message.value, 'message');
      expect(NotificationType.goal.value, 'goal');
      expect(NotificationType.reminder.value, 'reminder');
      expect(NotificationType.system.value, 'system');
      expect(NotificationType.progress.value, 'progress');
      expect(NotificationType.quote.value, 'quote');
      expect(NotificationType.alert.value, 'alert');
      expect(NotificationType.community.value, 'community');
    });

    test('fromString parses known types', () {
      expect(NotificationType.fromString('general'), NotificationType.general);
      expect(NotificationType.fromString('session'), NotificationType.session);
      expect(NotificationType.fromString('message'), NotificationType.message);
      expect(NotificationType.fromString('goal'), NotificationType.goal);
      expect(
        NotificationType.fromString('reminder'),
        NotificationType.reminder,
      );
      expect(NotificationType.fromString('system'), NotificationType.system);
    });

    test('fromString maps backend event types', () {
      expect(
        NotificationType.fromString('COURSE_STARTED'),
        NotificationType.progress,
      );
      expect(
        NotificationType.fromString('MODULE_COMPLETED'),
        NotificationType.progress,
      );
      expect(
        NotificationType.fromString('QUIZ_PASSED'),
        NotificationType.progress,
      );
      expect(
        NotificationType.fromString('QUIZ_FAILED'),
        NotificationType.progress,
      );
      expect(
        NotificationType.fromString('COURSE_COMPLETED'),
        NotificationType.progress,
      );
      expect(NotificationType.fromString('NEW_QUOTE'), NotificationType.quote);
      expect(NotificationType.fromString('RISK_ALERT'), NotificationType.alert);
      expect(
        NotificationType.fromString('RISK_RESOLVED'),
        NotificationType.alert,
      );
      expect(NotificationType.fromString('NEW_USER'), NotificationType.message);
      expect(
        NotificationType.fromString('CLAIM_ACCOUNT'),
        NotificationType.message,
      );
      expect(
        NotificationType.fromString('MENTEE_ADDED'),
        NotificationType.message,
      );
      expect(
        NotificationType.fromString('SHOP_PURCHASE'),
        NotificationType.community,
      );
      expect(
        NotificationType.fromString('EVENT_REGISTRATION'),
        NotificationType.reminder,
      );
      expect(
        NotificationType.fromString('COURSE_REMINDER'),
        NotificationType.reminder,
      );
      expect(
        NotificationType.fromString('CERTIFICATION'),
        NotificationType.goal,
      );
      expect(
        NotificationType.fromString('REPORT_APPROVED'),
        NotificationType.session,
      );
    });

    test('fromString returns general for unknown values', () {
      expect(NotificationType.fromString('unknown'), NotificationType.general);
      expect(NotificationType.fromString(''), NotificationType.general);
    });
  });
}
