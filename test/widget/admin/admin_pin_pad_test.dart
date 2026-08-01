import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/core/auth/admin_pin_pad.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  Widget wrap(Widget child) => EasyLocalization(
    supportedLocales: const [Locale('en')],
    path: 'assets/translations',
    fallbackLocale: const Locale('en'),
    child: MaterialApp(
      localizationsDelegates: const [],
      home: Scaffold(body: child),
    ),
  );

  testWidgets('PIN pad sheet shows title and digit keys', (tester) async {
    await tester.pumpWidget(
      wrap(
        const AdminPinPadSheet(
          title: 'Confirm PIN',
          subtitle: 'Enter 4 digits',
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Confirm PIN'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('9'), findsOneWidget);
  });

  testWidgets('PIN setup form submits matching PIN', (tester) async {
    var submitted = '';
    await tester.pumpWidget(
      wrap(
        AdminPinSetupForm(
          onSubmit: (pin, {currentPin}) async {
            submitted = pin;
          },
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    for (final digit in ['5', '6', '7', '8']) {
      await tester.tap(find.text(digit));
      await tester.pump();
    }
    for (final digit in ['5', '6', '7', '8']) {
      await tester.tap(find.text(digit));
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 50));

    expect(submitted, '5678');
  });
}
