import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omundu/core/layout/horizontal_menu.dart';

import '../responsive_test_helper.dart';

void main() {
  for (final width in [320.0, 768.0, 1440.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        'category menus stay on one scrollable line at $width/$scale',
        (tester) async {
          const labels = [
            'Prioritaires',
            'Toutes',
            'Rapports',
            'Mentorat',
            'Formation et certificats',
            'Non lues',
          ];
          await pumpLocalizedApp(
            tester,
            size: Size(width, 844),
            home: MediaQuery(
              data: MediaQueryData(
                size: Size(width, 844),
                textScaler: TextScaler.linear(scale),
              ),
              child: Scaffold(
                body: HorizontalMenuBar(
                  children: [
                    for (final label in labels)
                      ChoiceChip(
                        label: Text(label),
                        selected: label == labels.first,
                        onSelected: (_) {},
                      ),
                  ],
                ),
              ),
            ),
          );
          final top = tester.getTopLeft(find.byType(ChoiceChip).first).dy;
          for (final label in labels) {
            expect(
              tester.getTopLeft(find.widgetWithText(ChoiceChip, label)).dy,
              closeTo(top, 0.1),
            );
          }
          await tester.ensureVisible(find.text(labels.last));
          await tester.pumpAndSettle();
          expect(
            tester.getRect(find.text(labels.last)).right,
            lessThanOrEqualTo(width),
          );
          expectNoFlutterException(tester);
        },
      );
    }
  }

  for (final kind in [PointerDeviceKind.touch, PointerDeviceKind.mouse]) {
    testWidgets('menu scrolls by dragging with $kind', (tester) async {
      await pumpLocalizedApp(
        tester,
        size: const Size(320, 844),
        home: Scaffold(
          body: HorizontalMenuBar(
            children: [
              for (var i = 0; i < 8; i++)
                ChoiceChip(
                  label: Text('Category $i'),
                  selected: false,
                  onSelected: (_) {},
                ),
            ],
          ),
        ),
      );
      final before = tester.getRect(find.text('Category 7')).left;
      await tester.drag(
        find.byType(HorizontalMenuBar),
        const Offset(-1000, 0),
        kind: kind,
      );
      await tester.pumpAndSettle();
      expect(tester.getRect(find.text('Category 7')).left, lessThan(before));
      expectNoFlutterException(tester);
    });
  }
}
