import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omundu/features/auth/view/registration_view.dart';

import '../responsive_test_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('registration defaults to email and shows phone as coming soon', (
    tester,
  ) async {
    await pumpResponsiveScreen(
      tester,
      size: const Size(390, 844),
      child: const RegistrationView(),
    );

    expect(find.byKey(const Key('authIdentifierEmailField')), findsOneWidget);
    expect(find.byKey(const Key('authPhoneComingSoon')), findsNothing);

    await tester.tap(find.byKey(const Key('authIdentifierPhoneTab')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('authPhoneComingSoon')), findsOneWidget);
    expect(find.byKey(const Key('authIdentifierPhoneField')), findsOneWidget);
    expect(find.byKey(const Key('authIdentifierEmailField')), findsNothing);

    final phoneField = tester.widget<TextField>(
      find.byKey(const Key('authIdentifierPhoneField')),
    );
    expect(phoneField.enabled, isFalse);

    await tester.tap(find.byKey(const Key('authUseEmailInstead')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('authIdentifierEmailField')), findsOneWidget);
    expect(find.byKey(const Key('authPhoneComingSoon')), findsNothing);
  });
}
