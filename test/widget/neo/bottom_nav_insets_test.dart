import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omundu/core/platform/system_bars.dart';
import 'package:omundu/features/home/widgets/bottom_nav_bar.dart';

void main() {
  test('system bar styles do not send deprecated color properties', () {
    for (final style in [systemBarsOnLight, systemBarsOnDarkNav]) {
      expect(style.statusBarColor, isNull);
      expect(style.systemNavigationBarColor, isNull);
    }
    expect(
      systemBarsOnDarkNav.systemNavigationBarIconBrightness,
      Brightness.light,
    );
  });

  for (final bottom in [24.0, 48.0]) {
    testWidgets('navigation draws behind the $bottom px system inset', (
      tester,
    ) async {
      const key = Key('navigation');
      var selected = -1;
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              padding: EdgeInsets.fromLTRB(30, 26, 18, bottom),
            ),
            child: Scaffold(
              bottomNavigationBar: BottomNavBar(
                key: key,
                currentIndex: 0,
                items: const [
                  HomeNavItem(
                    label: 'Home',
                    icon: Icons.home,
                    activeIcon: Icons.home,
                  ),
                ],
                onTap: (index) => selected = index,
              ),
            ),
          ),
        ),
      );
      final nav = tester.getRect(find.byKey(key));
      final caption = tester.getRect(find.text('Home'));
      expect(
        nav.bottom,
        tester.view.physicalSize.height / tester.view.devicePixelRatio,
      );
      expect(caption.bottom, lessThanOrEqualTo(nav.bottom - bottom));
      await tester.tap(find.text('Home'));
      expect(selected, 0);
      expect(tester.takeException(), isNull);
    });
  }
}
