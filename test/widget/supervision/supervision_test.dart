import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:omundu/core/di/current_user_provider.dart';
import 'package:omundu/features/admin/model/admin_models.dart';
import 'package:omundu/features/auth/model/user_model.dart';
import 'package:omundu/features/home/widgets/risk_board.dart';
import 'package:omundu/features/supervision/supervision_providers.dart';

import '../responsive_test_helper.dart';

RiskFlagModel _risk(
  String id, {
  String progress = 'OPEN',
  String status = 'PENDING',
  List<RiskEventModel> events = const [],
}) => RiskFlagModel(
  id: id,
  type: 'ABSENTEEISM',
  severity: 'HIGH',
  status: status,
  menteeId: 'mentee-$id',
  menteeName: 'Awa $id',
  reporterName: 'Kelly',
  notes: 'Absente depuis 2 semaines',
  createdAt: DateTime(2026, 10, 6),
  progress: progress,
  progressNotes: progress == 'FOLLOW_UP' ? 'Appel prévu jeudi' : '',
  events: events,
);

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  test(
    'dashboard report rows become report models even without session ids',
    () {
      final report = reportFromDashboard({
        'id': 'r1',
        'mentorName': 'Kelly Tamba',
        'status': 'PROCESSING',
        'weekStartDate': '2026-10-07',
        'notes': 'Séance sur la confiance en soi',
        'sessions': [
          {'menteeName': 'Awa', 'status': 'PRESENT', 'mentee': 'm1'},
          {'mentee_name': 'Bih', 'status': 'ABSENT', 'mentee_id': 'm2'},
        ],
        'proofs': [
          {'id': 'p1', 'imageUrl': 'https://example.org/a.jpg'},
        ],
      });
      expect(report.mentorName, 'Kelly Tamba');
      expect(report.weekStartDate, DateTime(2026, 10, 7));
      expect(report.sessions.map((s) => s.status), ['PRESENT', 'ABSENT']);
      expect(report.sessions.last.menteeId, 'm2');
      expect(report.proofs.single.imageUrl, 'https://example.org/a.jpg');
      expect(reportNeedsReview({'status': 'PROCESSING'}), isTrue);
      expect(reportNeedsReview({'status': 'APPROVED'}), isFalse);
    },
  );

  testWidgets(
    'risk board shows the follow-up step, its history and the next actions',
    (tester) async {
      final chief = UserModel.empty().copyWith(role: UserRole.sectorChief);
      await pumpLocalizedApp(
        tester,
        locale: const Locale('fr'),
        size: const Size(360, 1400),
        overrides: [currentUserProvider.overrideWith((ref) async => chief)],
        home: Scaffold(
          body: SingleChildScrollView(
            child: RiskBoard(
              onChanged: () {},
              risks: [
                _risk(
                  '1',
                  progress: 'FOLLOW_UP',
                  events: [
                    RiskEventModel(
                      progress: 'FOLLOW_UP',
                      notes: 'Appel prévu jeudi',
                      authorName: 'Chef',
                      createdAt: DateTime(2026, 10, 8),
                    ),
                    RiskEventModel(
                      progress: 'OPEN',
                      notes: '',
                      authorName: '',
                      createdAt: DateTime(2026, 10, 6),
                    ),
                  ],
                ),
                _risk('2', progress: 'RESOLVED', status: 'RESOLVED'),
              ],
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Ouverts (1)'), findsOneWidget);
      expect(find.text('Suivi en cours'), findsOneWidget);
      expect(find.text('Appel prévu jeudi'), findsOneWidget);
      expect(find.text('Intervention lancée'), findsOneWidget);
      expect(find.text('Résolu'), findsOneWidget);
      expect(find.text('Suivi'), findsNothing);
      expect(find.text('Fiche'), findsOneWidget);

      await tester.tap(find.text('Voir l’historique (2 étapes)'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Chef — Appel prévu jeudi'), findsOneWidget);

      await tester.tap(find.text('Résolus (1)'));
      await tester.pumpAndSettle();
      expect(find.text('Awa 2 (signalé par la mentore Kelly)'), findsOneWidget);
      expect(find.text('Intervention lancée'), findsNothing);
    },
  );
}
