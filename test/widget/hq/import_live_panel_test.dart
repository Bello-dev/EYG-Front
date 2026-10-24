import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omundu/features/hq/view/import_live_panel.dart';

import '../responsive_test_helper.dart';

void main() {
  for (final language in ['en', 'fr']) {
    for (final status in ['VALIDATING', 'READY']) {
      testWidgets('verification $status in $language hides import activity', (
        tester,
      ) async {
        await pumpLocalizedApp(
          tester,
          locale: Locale(language),
          size: const Size(320, 1000),
          home: TickerMode(
            enabled: false,
            child: Scaffold(
              body: SingleChildScrollView(
                child: ImportLivePanel(
                  connected: true,
                  job: {
                    'filename': 'participants.xlsx',
                    'status': status,
                    'total': 1200,
                    'invalid': 2,
                    'recent': const [
                      {
                        'number': 2,
                        'status': 'INVALID',
                        'data': {'prenom': 'Hidden participant'},
                      },
                    ],
                  },
                ),
              ),
            ),
          ),
        );
        expect(find.textContaining('Hidden participant'), findsNothing);
        expect(find.textContaining('1200'), findsOneWidget);
        expect(find.textContaining('1198'), findsOneWidget);
        final bar = tester.widget<LinearProgressIndicator>(
          find.byType(LinearProgressIndicator),
        );
        expect(bar.value, status == 'READY' ? 1 : null);
        expect(find.textContaining('field_import.'), findsNothing);
        expectNoFlutterException(tester);
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
  testWidgets('new completed rows appear progressively, latest first', (
    tester,
  ) async {
    final state = ValueNotifier<Map<String, dynamic>>({
      'id': 'test',
      'filename': 'test.xlsx',
      'status': 'RUNNING',
      'total': 3,
      'processed': 0,
      'failed': 0,
      'invalid': 0,
      'recent': <dynamic>[],
    });
    await pumpLocalizedApp(
      tester,
      size: const Size(400, 1000),
      home: Scaffold(
        body: SingleChildScrollView(
          child: ValueListenableBuilder(
            valueListenable: state,
            builder: (_, job, _) => ImportLivePanel(job: job, connected: true),
          ),
        ),
      ),
    );
    state.value = {
      ...state.value,
      'processed': 2,
      'recent': [
        {
          'number': 3,
          'data': {'prenom': 'Newer'},
          'status': 'DONE',
          'updated_at': '2026-10-22T12:00:02Z',
        },
        {
          'number': 2,
          'data': {'prenom': 'Older'},
          'status': 'DONE',
          'updated_at': '2026-10-22T12:00:01Z',
        },
      ],
    };
    await tester.pump();
    expect(find.textContaining('Newer'), findsNothing);
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.textContaining('Older'), findsOneWidget);
    expect(find.textContaining('Newer'), findsNothing);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      tester.getTopLeft(find.textContaining('Newer')).dy,
      lessThan(tester.getTopLeft(find.textContaining('Older')).dy),
    );
    state.value = {...state.value};
    await tester.pumpAndSettle();
    expect(find.textContaining('Newer'), findsOneWidget);
    expectNoFlutterException(tester);
    await tester.pumpWidget(const SizedBox());
    state.dispose();
  });
}
