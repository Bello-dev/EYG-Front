import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:omundu/core/di/current_user_provider.dart';
import 'package:omundu/features/auth/model/user_model.dart';
import 'package:omundu/features/supervision/supervision_providers.dart';
import 'package:omundu/features/supervision/view/sector_reports_view.dart';

import '../responsive_test_helper.dart';

Map<String, dynamic> _row(
  String id,
  String mentor,
  DateTime date, {
  String status = 'PROCESSING',
  List<String> present = const [],
}) => {
  'id': id,
  'mentorName': mentor,
  'mentorCity': 'Bamenda',
  'weekStartDate': date.toIso8601String().split('T').first,
  'status': status,
  'createdAt': date.toIso8601String(),
  'sessionCount': present.length,
  'presentCount': present.length,
  'sessions': [
    for (var i = 0; i < present.length; i++)
      {
        'id': '$id-$i',
        'menteeId': 'm$i',
        'menteeName': present[i],
        'status': 'PRESENT',
      },
  ],
  'notes': 'Séance sur la confiance',
  'proofs': const [],
};

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  testWidgets(
    'reports are newest first, searchable by mentee and filtered by period',
    (tester) async {
      final now = DateTime.now();
      await pumpLocalizedApp(
        tester,
        locale: const Locale('fr'),
        size: const Size(390, 2400),
        home: const SectorReportsView(),
        overrides: [
          currentUserProvider.overrideWith(
            (ref) async => UserModel.empty().copyWith(role: UserRole.adminHq),
          ),
          sectorReportsProvider.overrideWith(
            (ref, mentorId) async => [
              _row(
                'old',
                'Awa Ngono',
                now.subtract(const Duration(days: 40)),
                status: 'APPROVED',
                present: ['Bih Tamba'],
              ),
              _row('new', 'Kelly Fon', now, present: ['Clarisse Ebogo']),
            ],
          ),
        ],
      );
      expect(tester.takeException(), isNull);

      final kelly = tester.getTopLeft(find.text('Kelly Fon')).dy;
      final awa = tester.getTopLeft(find.text('Awa Ngono')).dy;
      expect(kelly, lessThan(awa));
      expect(find.text("Aujourd'hui"), findsWidgets);

      await tester.enterText(find.byType(TextField).first, 'clarisse');
      await tester.pumpAndSettle();
      expect(find.text('Kelly Fon'), findsOneWidget);
      expect(find.text('Awa Ngono'), findsNothing);

      await tester.enterText(find.byType(TextField).first, '');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('7 derniers jours'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('7 derniers jours'));
      await tester.pumpAndSettle();
      expect(find.text('Kelly Fon'), findsOneWidget);
      expect(find.text('Awa Ngono'), findsNothing);
      expect(find.text('1 rapport(s) affiché(s)'), findsOneWidget);
    },
  );
}
