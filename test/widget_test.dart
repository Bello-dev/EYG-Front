import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omundu/core/constants/app_constants.dart';
import 'package:omundu/core/constants/asset_paths.dart';
import 'package:omundu/core/theme/app_colors.dart';

void main() {
  test('Omundu app metadata is configured', () {
    expect(AppConstants.appName, 'Omundu');
    expect(AppColors.primary, const Color(0xFF1758A6));
    expect(AppColors.orange, const Color(0xFFEC5B27));
  });

  testWidgets('Omundu logos load', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 200,
            height: 200,
            child: Column(
              children: [
                SizedBox(
                  height: 40,
                  child: SvgPicture.asset(AssetPaths.logoFull),
                ),
                SizedBox(
                  height: 80,
                  child: SvgPicture.asset(AssetPaths.logoIcon),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.byType(SvgPicture), findsNWidgets(2));
  });
}
