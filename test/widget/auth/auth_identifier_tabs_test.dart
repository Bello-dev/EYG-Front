import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omundu/features/auth/view/registration_view.dart';

import '../responsive_test_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('registration defaults to email and switches to phone', (
    tester,
  ) async {
    await pumpResponsiveScreen(
      tester,
      size: const Size(390, 844),
      child: const RegistrationView(),
    );

    expect(find.byKey(const Key('authIdentifierEmailField')), findsOneWidget);
    expect(find.byKey(const Key('authIdentifierPhoneField')), findsNothing);

    await tester.tap(find.byKey(const Key('authIdentifierPhoneTab')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('authIdentifierPhoneField')), findsOneWidget);
    expect(find.byKey(const Key('authIdentifierEmailField')), findsNothing);

    await tester.tap(find.byKey(const Key('authIdentifierEmailTab')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('authIdentifierEmailField')), findsOneWidget);
    expect(find.byKey(const Key('authIdentifierPhoneField')), findsNothing);
  });
}
