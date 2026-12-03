import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omundu/features/home/widgets/weekly_guide_card.dart';

import 'responsive_test_helper.dart';

void main() {
  testWidgets('publishing form fits a narrow screen in French', (tester) async {
    await pumpLocalizedApp(
      tester,
      locale: const Locale('fr'),
      size: const Size(320, 600),
      overrides: [
        weeklyGuidesProvider.overrideWith((ref) async => {'can_publish': true}),
      ],
      home: const Scaffold(body: WeeklyGuideCard(isAdmin: false)),
    );
    await tester.tap(find.text('Ajouter le guide'));
    await tester.pumpAndSettle();
    expect(find.text('Publier et notifier'), findsOneWidget);
    expect(find.text('Choisir un PDF (10 Mo maximum)'), findsOneWidget);
    expectNoFlutterException(tester);
  });

  testWidgets('learner sees the guide but cannot publish', (tester) async {
    await pumpLocalizedApp(
      tester,
      overrides: [
        weeklyGuidesProvider.overrideWith(
          (ref) async => {
            'can_publish': false,
            'guides': [
              {
                'id': 'guide-1',
                'title': 'Planning our first session',
                'scope': 'national',
                'week_start': '2026-11-30',
              },
            ],
          },
        ),
      ],
      home: const Scaffold(body: WeeklyGuideCard(isAdmin: false)),
    );
    expect(find.text('Planning our first session'), findsOneWidget);
    expect(find.byTooltip('Download PDF'), findsOneWidget);
    expect(find.text('Add the guide'), findsNothing);
    expectNoFlutterException(tester);
  });
}
