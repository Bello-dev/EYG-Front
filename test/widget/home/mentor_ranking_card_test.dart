import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omundu/features/admin/provider/admin_provider.dart';
import 'package:omundu/features/home/widgets/mentor_ranking_card.dart';

import '../responsive_test_helper.dart';

Map<String, dynamic> _row(int rank, String name, double score) => {
  'rank': rank,
  'mentor_id': 'm$rank',
  'name': name,
  'city': 'Bamenda',
  'score': score,
  'presence_percent': 90,
  'mentees_present': 4,
  'meetings': 3,
  'weeks_reported': 2,
  'weeks_expected': 2,
};

Future<void> _pump(
  WidgetTester tester,
  Widget child,
  Map<String, dynamic> data, {
  double width = 360,
}) async {
  await pumpLocalizedApp(
    tester,
    locale: const Locale('fr'),
    size: Size(width, 900),
    overrides: [
      mentorRankingProvider.overrideWith((ref, period) async => data),
    ],
    home: Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: child,
      ),
    ),
  );
}

void main() {
  testWidgets('admin card shows the podium and expands to the full list', (
    tester,
  ) async {
    await _pump(tester, const MentorRankingCard(), {
      'label': 'Octobre 2026',
      'total': 4,
      'rows': [
        _row(1, 'Awa Ngono', 92.5),
        _row(2, 'Kelly Tamba', 81),
        _row(3, 'Philip Ayuk', 64),
        _row(4, 'Dellany Fon', 40),
      ],
    }, width: 320);

    expect(tester.takeException(), isNull);
    expect(find.text('Octobre 2026'), findsOneWidget);
    expect(find.text('92.5 pts'), findsOneWidget);
    expect(find.text('Dellany Fon'), findsNothing);

    await tester.tap(find.text('Voir les 4 mentores'));
    await tester.pumpAndSettle();
    expect(find.text('Dellany Fon'), findsOneWidget);
  });

  testWidgets('mentor chip shows her own rank', (tester) async {
    await _pump(tester, const MentorOwnRankChip(), {
      'label': 'Octobre 2026',
      'total': 17,
      'rows': [_row(3, 'Awa Ngono', 82)],
    });

    expect(find.text('Votre rang ce mois : 3 sur 17 · 82 pts'), findsOneWidget);
  });

  testWidgets('empty period explains when the ranking starts', (tester) async {
    await _pump(tester, const MentorRankingCard(), {
      'label': 'Octobre 2026',
      'total': 0,
      'rows': [],
    });

    expect(find.textContaining('premier rapport hebdomadaire'), findsOneWidget);
  });
}
