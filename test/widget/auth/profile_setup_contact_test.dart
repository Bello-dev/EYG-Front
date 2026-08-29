import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omundu/core/di/current_user_provider.dart';
import 'package:omundu/features/auth/model/user_model.dart';
import 'package:omundu/features/auth/view/profile_setup_view.dart';

import '../responsive_test_helper.dart';

UserModel _user({required String phone, String? email}) => UserModel(
  id: 'user-1',
  phone: phone,
  email: email,
  displayName: 'Amina',
  role: UserRole.mentee,
  createdAt: DateTime(2024),
  updatedAt: DateTime(2024),
);

Future<void> _pumpProfileSetup(WidgetTester tester, UserModel user) async {
  await pumpLocalizedApp(
    tester,
    withProviderScope: false,
    home: ProviderScope(
      overrides: [currentUserProvider.overrideWith((ref) async => user)],
      child: const ProfileSetupView(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('email login shows a phone field and hides email', (
    tester,
  ) async {
    await _pumpProfileSetup(
      tester,
      _user(phone: 'em_deadbeef1234', email: 'amina@test.com'),
    );

    expect(find.byKey(const Key('profileSetupPhoneField')), findsOneWidget);
    expect(find.byKey(const Key('profileSetupEmailField')), findsNothing);
    expectNoFlutterException(tester);
  });

  testWidgets('phone login shows an email field and hides phone', (
    tester,
  ) async {
    await _pumpProfileSetup(tester, _user(phone: '+237655000000'));

    expect(find.byKey(const Key('profileSetupEmailField')), findsOneWidget);
    expect(find.byKey(const Key('profileSetupPhoneField')), findsNothing);
    expectNoFlutterException(tester);
  });

  testWidgets('user with both contacts skips extra fields', (tester) async {
    await _pumpProfileSetup(
      tester,
      _user(phone: '+237655000000', email: 'amina@test.com'),
    );

    expect(find.byKey(const Key('profileSetupPhoneField')), findsNothing);
    expect(find.byKey(const Key('profileSetupEmailField')), findsNothing);
    expectNoFlutterException(tester);
  });
}
