import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omundu/core/di/current_user_provider.dart';
import 'package:omundu/features/auth/model/user_model.dart';
import 'package:omundu/features/notifications/model/notification_model.dart';
import 'package:omundu/features/notifications/providers/notification_provider.dart';
import 'package:omundu/features/notifications/view/notifications_view.dart';

import '../responsive_test_helper.dart';

class _Inbox extends NotificationNotifier {
  _Inbox(super.ref) {
    state = NotificationState(
      unreadCount: 1,
      notifications: [
        NotificationModel(
          id: 'alert',
          title: 'Important safeguarding alert',
          body: 'Please review this report.',
          backendType: 'RISK_ALERT',
          type: NotificationType.alert,
          createdAt: DateTime(2026),
        ),
      ],
    );
  }
  String? category;
  bool cleared = false;

  @override
  Future<void> loadNotifications({
    bool silent = false,
    String? category,
  }) async {
    this.category = category;
  }

  @override
  Future<void> loadUnreadCount() async {}

  @override
  Future<void> clearAll() async {
    cleared = true;
    state = const NotificationState();
  }
}

void main() {
  for (final language in ['fr', 'en']) {
    testWidgets(
      'inbox filters and confirmation work at narrow width $language',
      (tester) async {
        late _Inbox notifier;
        await pumpLocalizedApp(
          tester,
          locale: Locale(language),
          size: const Size(320, 1000),
          home: const MediaQuery(
            data: MediaQueryData(
              size: Size(320, 1000),
              textScaler: TextScaler.linear(2),
            ),
            child: NotificationsView(),
          ),
          overrides: [
            currentUserProvider.overrideWith(
              (ref) async => UserModel.empty().copyWith(role: UserRole.adminHq),
            ),
            notificationProvider.overrideWith((ref) => notifier = _Inbox(ref)),
          ],
        );
        expect(notifier.category, 'priority');
        expect(find.text('Important safeguarding alert'), findsOneWidget);
        await tester.ensureVisible(
          find.text(language == 'fr' ? 'Toutes' : 'All'),
        );
        await tester.tap(find.text(language == 'fr' ? 'Toutes' : 'All'));
        await tester.pumpAndSettle();
        expect(notifier.category, 'all');
        await tester.tap(find.byIcon(Icons.delete_sweep_outlined));
        await tester.pumpAndSettle();
        expect(notifier.cleared, isFalse);
        await tester.tap(
          find
              .text(
                language == 'fr' ? 'Tout supprimer' : 'Clear all notifications',
              )
              .last,
        );
        await tester.pumpAndSettle();
        expect(notifier.cleared, isTrue);
        expect(find.text('Important safeguarding alert'), findsNothing);
        expectNoFlutterException(tester);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
}
