import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:omundu/core/di/current_user_provider.dart';
import 'package:omundu/core/di/service_locator.dart';
import 'package:omundu/core/network/api_client.dart';
import 'package:omundu/features/auth/model/user_model.dart';
import 'package:omundu/features/supervision/view/mentor_assignment_requests_view.dart';
import 'package:omundu/features/supervision/view/missing_reports_view.dart';

import 'responsive_test_helper.dart';

class _Client extends Mock implements ApiClient {}

void main() {
  for (final language in ['en', 'fr']) {
    for (final width in [320.0, 575.0, 768.0, 1440.0, 2560.0]) {
      for (final requests in [false, true]) {
        testWidgets('supervision $requests $language at $width', (
          tester,
        ) async {
          final client = _Client();
          when(() => client.get<dynamic>(any())).thenAnswer((invocation) async {
            final path = invocation.positionalArguments.first as String;
            final dynamic data;
            if (path.contains('compliance')) {
              data = {
                'rows': [
                  {
                    'mentor_id': 'mentor',
                    'name': 'Mentor with a long name for accessibility',
                    'city': 'Douala',
                    'mentee_count': 5,
                  },
                ],
              };
            } else if (path.contains('assignment-requests')) {
              data = [
                {
                  'id': 'request',
                  'mentee_name': 'Mentee with a long name',
                  'locality': 'Douala',
                },
              ];
            } else {
              data = [
                {
                  'mentor_profile_id': 'mentor',
                  'display_name': 'Available certified mentor',
                  'mentee_count': 4,
                },
              ];
            }
            return Response(
              data: data,
              requestOptions: RequestOptions(path: path),
            );
          });
          await pumpLocalizedApp(
            tester,
            locale: Locale(language),
            size: Size(width, 1000),
            home: MediaQuery(
              data: MediaQueryData(
                size: Size(width, 1000),
                textScaler: const TextScaler.linear(2),
              ),
              child: requests
                  ? const MentorAssignmentRequestsView()
                  : const MissingReportsView(),
            ),
            overrides: [
              apiClientProvider.overrideWithValue(client),
              appDatabaseProvider.overrideWithValue(null),
              currentUserProvider.overrideWith(
                (ref) async =>
                    UserModel.empty().copyWith(role: UserRole.sectorChief),
              ),
            ],
          );
          await tester.scrollUntilVisible(
            find.textContaining(requests ? 'Mentee with' : 'Mentor with'),
            200,
            scrollable: find.byType(Scrollable).first,
          );
          expectNoFlutterException(tester);
          expect(
            find.textContaining(requests ? 'Mentee with' : 'Mentor with'),
            findsOneWidget,
          );
          await tester.pumpWidget(const SizedBox());
        });
      }
    }
  }
}
