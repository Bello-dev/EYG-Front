// Basic widget test for MentorHer app.

import 'package:flutter_test/flutter_test.dart';

import 'package:mentor_her/app.dart';

void main() {
  testWidgets('MentorHer app smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MentorHerApp());

    // Verify that the app renders without errors.
    expect(find.text('Splash Screen'), findsOneWidget);
  });
}
