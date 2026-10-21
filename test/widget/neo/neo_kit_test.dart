import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:omundu/core/neo/neo.dart';
import 'package:omundu/features/reporting/model/report_model.dart';
import 'package:omundu/features/reporting/widgets/neo_report_body.dart';

import '../responsive_test_helper.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  double width = 320,
}) async {
  await pumpLocalizedApp(
    tester,
    locale: const Locale('fr'),
    size: Size(width, 1400),
    home: Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: child,
      ),
    ),
  );
}

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  testWidgets('report body shows attendance, story and the reviewer reply', (
    tester,
  ) async {
    final report = ReportModel(
      id: 'r1',
      mentorId: 'm1',
      weekStartDate: DateTime(2026, 10, 7),
      status: 'APPROVED',
      notes: 'Séance sur la confiance en soi.',
      reviewNotes: 'Bravo pour la régularité.',
      reviewerName: 'Clarisse',
      sessionModeLabel: 'Présentiel',
      sessionDurationLabel: '2h',
      sessions: const [
        ReportSessionModel(
          id: 's1',
          menteeId: 'a',
          menteeName: 'Awa Ngono',
          status: 'PRESENT',
        ),
        ReportSessionModel(
          id: 's2',
          menteeId: 'b',
          menteeName: 'Kelly Tamba',
          status: 'ABSENT',
        ),
      ],
      createdAt: DateTime(2026, 10, 7),
    );

    await _pump(tester, NeoReportBody(report: report));

    expect(tester.takeException(), isNull);
    expect(find.text('1 / 2 présentes'), findsOneWidget);
    expect(find.text('Awa Ngono'), findsOneWidget);
    expect(find.text('Réponse de Clarisse'), findsOneWidget);
    expect(find.text('Séance sur la confiance en soi.'), findsOneWidget);
    expect(find.text('Présentiel · 2h'), findsOneWidget);
  });

  testWidgets('confirm drawer returns the chosen answer', (tester) async {
    bool? answer;
    await pumpLocalizedApp(
      tester,
      locale: const Locale('fr'),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () async => answer = await showNeoConfirm(
                context,
                title: 'Supprimer ?',
                confirmLabel: 'Oui',
                danger: true,
              ),
              child: const Text('ouvrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();
    expect(find.text('Supprimer ?'), findsOneWidget);
    await tester.tap(find.text('Oui'));
    await tester.pumpAndSettle();
    expect(answer, isTrue);
  });

  testWidgets('PIN drawer returns the typed code', (tester) async {
    String? pin;
    await pumpLocalizedApp(
      tester,
      locale: const Locale('fr'),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () async => pin = await showNeoPinDrawer(context),
              child: const Text('pin'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('pin'));
    await tester.pumpAndSettle();
    for (final digit in ['1', '9', '8', '4']) {
      await tester.tap(find.text(digit));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(pin, '1984');
  });

  testWidgets('stat grid and empty state fit a narrow phone', (tester) async {
    await _pump(
      tester,
      const Column(
        children: [
          NeoStatGrid(
            columns: 3,
            tiles: [
              NeoStatTile(value: '12', label: 'Apprenantes'),
              NeoStatTile(value: '64%', label: 'Progression moyenne'),
              NeoStatTile(value: '3', label: 'Certifiées'),
            ],
          ),
          SizedBox(height: 14),
          NeoEmptyState(
            title: 'Rien pour l’instant',
            message: 'Ajoutez une première apprenante.',
          ),
        ],
      ),
      width: 300,
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Progression moyenne'), findsOneWidget);
  });
}
