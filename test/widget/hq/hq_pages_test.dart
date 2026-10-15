import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:omundu/core/di/current_user_provider.dart';
import 'package:omundu/features/admin/model/admin_models.dart';
import 'package:omundu/features/admin/provider/admin_provider.dart';
import 'package:omundu/features/auth/model/user_model.dart';
import 'package:omundu/features/hq/view/hq_people_views.dart';
import 'package:omundu/features/hq/view/hq_quotes_view.dart';

MentorStatsModel _mentor(String id, String name, {bool certified = true, int week = 1, List<RiskFlagModel> risks = const []}) => MentorStatsModel(
      mentorId: id,
      name: name,
      email: '$id@omundu.org',
      isCertified: certified,
      totalReports: 4,
      reportsThisWeek: week,
      totalMentees: 5,
      activeMentees: 4,
      lastActive: DateTime.now(),
      totalHours: 12,
      xpBalance: 300,
      riskFlags: risks,
    );

Future<void> _pump(WidgetTester tester, Widget child, List<Override> overrides) async {
  tester.view.physicalSize = const Size(360, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final admin = UserModel.empty().copyWith(role: UserRole.adminHq);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [currentUserProvider.overrideWith((ref) async => admin), ...overrides],
      child: MaterialApp(home: child),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  testWidgets('mentors page filters late mentors and those with alerts', (tester) async {
    final risk = RiskFlagModel(id: 'r', type: 'DROPOUT', severity: 'HIGH', status: 'PENDING', createdAt: DateTime(2026, 10, 1));
    await _pump(tester, const HqMentorsView(), [
      adminMentorsProvider.overrideWith((ref) async => [
            _mentor('a', 'Awa Ngono'),
            _mentor('b', 'Bih Tamba', week: 0),
            _mentor('c', 'Clara Fon', risks: [risk]),
          ]),
    ]);
    expect(tester.takeException(), isNull);
    expect(find.text('Awa Ngono'), findsOneWidget);
    expect(find.text('Bih Tamba'), findsOneWidget);
    expect(find.text('1 alerte'), findsOneWidget);

    await tester.ensureVisible(find.text('Avec alertes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Avec alertes'));
    await tester.pumpAndSettle();
    expect(find.text('Clara Fon'), findsOneWidget);
    expect(find.text('Awa Ngono'), findsNothing);
  });

  testWidgets('quotes page lists bilingual quotes with their status', (tester) async {
    final now = DateTime.now();
    await _pump(tester, const HqQuotesView(), [
      adminDailyQuotesProvider.overrideWith((ref) async => [
            AdminDailyQuoteModel(
              id: 'q1',
              textContent: 'Learning never stops',
              textContentEn: 'Learning never stops',
              textContentFr: 'Apprendre ne s’arrête jamais',
              author: 'Omundu',
              displayDate: now,
              startsAt: now.subtract(const Duration(hours: 1)),
              expiresAt: now.add(const Duration(days: 1)),
              isActive: true,
            ),
          ]),
    ]);
    expect(tester.takeException(), isNull);
    expect(find.text('« Apprendre ne s’arrête jamais »'), findsOneWidget);
    expect(find.text('EN · Learning never stops'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
  });
}
