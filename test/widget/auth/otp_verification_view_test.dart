import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/features/auth/view/otp_verification_view.dart';

import '../responsive_test_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('OTP verification screen renders on compact constraints', (
    tester,
  ) async {
    await pumpResponsiveScreen(
      tester,
      size: const Size(390, 640),
      child: const OTPVerificationView(),
    );

    expectNoFlutterException(tester);
    expect(find.byType(OTPVerificationView), findsOneWidget);
  });
}
