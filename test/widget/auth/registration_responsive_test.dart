import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/features/auth/view/registration_view.dart';

import '../responsive_test_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('registration renders without overflow on very small phones', (
    tester,
  ) async {
    await pumpResponsiveScreen(
      tester,
      size: const Size(320, 568),
      child: const RegistrationView(),
    );

    expectNoFlutterException(tester);
    expect(find.byType(RegistrationView), findsOneWidget);
  });
}
