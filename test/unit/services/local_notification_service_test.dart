import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omundu/core/services/local_notification_service.dart';

void main() {
  test('foreground push presentation includes native iOS details', () {
    final details = notificationDetailsForPush(
      const LocalPushContent(
        systemId: 1,
        title: 'Omundu',
        body: 'A report is ready.',
        payload: null,
      ),
    );
    expect(details.iOS, isNotNull);
    expect(details.iOS!.presentAlert, isTrue);
    expect(details.iOS!.presentSound, isTrue);
    expect(details.android, isNotNull);
  });

  group('stableLocalNotificationId', () {
    test('is deterministic and keeps distinct notification UUIDs separate', () {
      const first = '11111111-1111-1111-1111-111111111111';
      const second = '22222222-2222-2222-2222-222222222222';

      expect(
        stableLocalNotificationId(first),
        stableLocalNotificationId(first),
      );
      expect(
        stableLocalNotificationId(first),
        isNot(stableLocalNotificationId(second)),
      );
      expect(stableLocalNotificationId(first), greaterThan(0));
    });
  });

  group('localPushContentFromMessage', () {
    test('maps a protocol v2 data-only push', () {
      const notificationId = '11111111-1111-1111-1111-111111111111';
      const message = RemoteMessage(
        messageId: 'firebase-message-id',
        data: {
          'notification_id': notificationId,
          'type': 'COURSE_REMINDER',
          'title': 'Reprends ton cours',
          'body': 'Une nouvelle étape t’attend.',
        },
      );

      final content = localPushContentFromMessage(message);

      expect(content, isNotNull);
      expect(content!.systemId, stableLocalNotificationId(notificationId));
      expect(content.title, 'Reprends ton cours');
      expect(content.body, 'Une nouvelle étape t’attend.');
      expect(jsonDecode(content.payload!)['notification_id'], notificationId);
    });

    test('keeps protocol v1 notification payload compatibility', () {
      const message = RemoteMessage(
        messageId: 'legacy-message',
        notification: RemoteNotification(
          title: 'Événement',
          body: 'Ton inscription est confirmée.',
        ),
        data: {'notification_id': 'legacy-notification-id'},
      );

      final content = localPushContentFromMessage(message);

      expect(content, isNotNull);
      expect(content!.title, 'Événement');
      expect(content.body, 'Ton inscription est confirmée.');
      expect(
        content.systemId,
        stableLocalNotificationId('legacy-notification-id'),
      );
    });

    test(
      'does not invent an Omundu title when the payload only has a body',
      () {
        const quote =
            '« L’équilibre délicat du mentorat consiste à ne pas créer '
            'quelqu’un à son image, mais à lui donner la possibilité de '
            'se créer lui-même. »\n— Steven Spielberg';
        const message = RemoteMessage(
          messageId: 'daily-message',
          data: {
            'notification_id': '33333333-3333-3333-3333-333333333333',
            'type': 'NEW_QUOTE',
            'title': '',
            'body': quote,
          },
        );

        final content = localPushContentFromMessage(message);

        expect(content, isNotNull);
        expect(content!.title, isEmpty);
        expect(content.body, quote);
      },
    );

    test('expanded Android style keeps the full quote without shortening', () {
      const quote =
          '« L’équilibre délicat du mentorat consiste à ne pas créer '
          'quelqu’un à son image, mais à lui donner la possibilité de '
          'se créer lui-même. »\n— Steven Spielberg';
      final style = bigTextStyleForPush(title: 'Motivation ++', body: quote);

      expect(style.bigText, quote);
      expect(style.bigText.length, quote.length);
      expect(style.contentTitle, 'Motivation ++');
    });

    test('returns null when no visible content is present', () {
      const message = RemoteMessage(
        messageId: 'silent-message',
        data: {'type': 'SYNC_ONLY'},
      );

      expect(localPushContentFromMessage(message), isNull);
    });
  });
}
