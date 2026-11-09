import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omundu/core/layout/responsive.dart';
import 'package:omundu/core/neo/neo.dart';

import '../responsive_test_helper.dart';

void main() {
  test('large-screen typography preserves accessibility preferences', () {
    const phone = ResponsiveTextScaler(
      system: TextScaler.noScaling,
      width: 320,
    );
    const tablet = ResponsiveTextScaler(
      system: TextScaler.noScaling,
      width: 768,
    );
    const television = ResponsiveTextScaler(
      system: TextScaler.linear(2),
      width: 2560,
    );
    expect(phone.scale(16), 16);
    expect(tablet.scale(16), greaterThan(16));
    expect(television.scale(16), closeTo(43.2, 0.01));
  });
  for (final width in [320.0, 575.0, 768.0, 1440.0, 2560.0]) {
    testWidgets('page uses available width at $width', (tester) async {
      const marker = Key('page-content');
      await pumpLocalizedApp(
        tester,
        size: Size(width, 1000),
        home: const NeoPageScaffold(
          title: 'Page',
          showNav: false,
          children: [SizedBox(key: marker, height: 100)],
        ),
      );
      final rect = tester.getRect(find.byKey(marker));
      final gutter = MaquetteLayout.horizontalFor(width);
      expect(rect.left, closeTo(gutter, 0.1));
      expect(rect.right, closeTo(width - gutter, 0.1));
      expectNoFlutterException(tester);
    });

    testWidgets('shared page wrappers fill their parent at $width', (
      tester,
    ) async {
      const content = Key('responsive-content');
      const list = Key('responsive-list');
      await pumpLocalizedApp(
        tester,
        size: Size(width, 1000),
        home: const Scaffold(
          body: Column(
            children: [
              ResponsiveContent(child: SizedBox(key: content, height: 50)),
              ResponsiveWidthLimiter(child: SizedBox(key: list, height: 50)),
            ],
          ),
        ),
      );
      expect(tester.getSize(find.byKey(content)).width, width);
      expect(tester.getSize(find.byKey(list)).width, width);
      expectNoFlutterException(tester);
    });
  }

  testWidgets('explicit reading width remains opt-in', (tester) async {
    const marker = Key('reading-column');
    await pumpLocalizedApp(
      tester,
      size: const Size(1440, 1000),
      home: const Scaffold(
        body: ResponsiveContent(
          maxWidth: 680,
          child: SizedBox(key: marker, height: 100),
        ),
      ),
    );
    expect(tester.getSize(find.byKey(marker)).width, 680);
    expectNoFlutterException(tester);
  });
}
