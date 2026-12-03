import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omundu/core/di/current_user_provider.dart';
import 'package:omundu/core/neo/neo_layout.dart';
import 'package:omundu/core/widgets/profile_avatar.dart';
import 'package:omundu/features/home/widgets/home_neo_styles.dart';

void main() {
  for (final width in [320.0, 768.0, 1440.0]) {
    testWidgets(
      'avatar and bell stay at the end of a ${width.toInt()} px header',
      (tester) async {
        await tester.binding.setSurfaceSize(Size(width, 640));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        for (final germs in [null, 123456789]) {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                currentUserProvider.overrideWith((ref) async => null),
              ],
              child: MaterialApp(
                home: Scaffold(
                  body: Align(
                    alignment: Alignment.topCenter,
                    child: HomeTopBar(
                      germs: germs,
                      onNotifications: () {},
                      onProfile: () {},
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final avatar = tester.getRect(find.byType(ProfileAvatar));
          final bell = tester.getRect(find.byIcon(Icons.notifications_none));
          expect(
            avatar.right,
            closeTo(width - MaquetteLayout.horizontalFor(width), 1),
          );
          expect(bell.right, lessThan(avatar.left));
          expect(tester.takeException(), isNull);
        }
      },
    );
  }
}
