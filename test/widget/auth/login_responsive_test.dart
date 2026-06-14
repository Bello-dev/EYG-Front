import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/features/auth/view/login_view.dart';

import '../responsive_test_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('login renders without overflow on very small phones', (
    tester,
  ) async {
    await pumpResponsiveScreen(
      tester,
      size: const Size(320, 568),
      child: const LoginView(),
    );

    expectNoFlutterException(tester);
    expect(find.byType(LoginView), findsOneWidget);
  });
}
