import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:omundu/core/di/current_user_provider.dart';
import 'package:omundu/core/di/service_locator.dart';
import 'package:omundu/core/network/api_client.dart';
import 'package:omundu/features/admin/model/admin_models.dart';
import 'package:omundu/features/admin/provider/admin_provider.dart';
import 'package:omundu/features/auth/model/user_model.dart';
import 'package:omundu/features/hq/view/hq_imports_view.dart';

import '../responsive_test_helper.dart';

class _Client extends Mock implements ApiClient {}

void main() {
  for (final language in ['en', 'fr']) {
    for (final width in [320.0, 768.0, 1440.0]) {
      testWidgets('imports $language at $width with large text', (
        tester,
      ) async {
        final client = _Client();
        final job = <String, dynamic>{
          'id': 'job',
          'filename': 'participants.csv',
          'status': 'FINISHED',
          'total': 1,
          'invalid': 0,
          'processed': 1,
          'failed': 0,
          'preview': [
            {
              'number': 2,
              'data': {'prenom': 'Awa', 'nom': 'Example'},
              'status': 'DONE',
              'error': '',
              'delivery_status': 'ACCEPTED',
            },
          ],
        };
        when(() => client.get<List<dynamic>>('/admin/imports/')).thenAnswer(
          (_) async => Response(data: [job], requestOptions: RequestOptions()),
        );
        when(
          () => client.get<Map<String, dynamic>>('/admin/imports/job/'),
        ).thenAnswer(
          (_) async => Response(data: job, requestOptions: RequestOptions()),
        );
        await pumpLocalizedApp(
          tester,
          locale: Locale(language),
          size: Size(width, 1000),
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(2)),
              child: const HqImportsView(),
            ),
          ),
          overrides: [
            apiClientProvider.overrideWithValue(client),
            currentUserProvider.overrideWith(
              (ref) async => UserModel.empty().copyWith(role: UserRole.adminHq),
            ),
            adminCoursesProvider((
              search: '',
              status: 'published',
            )).overrideWith(
              (ref) async => [
                AdminCourseModel.fromJson({
                  'id': 'course',
                  'title':
                      'A long course title for field participant certification',
                }),
              ],
            ),
          ],
        );
        expectNoFlutterException(tester);
        final history = find.textContaining('participants.csv');
        await tester.scrollUntilVisible(history, 300);
        await Scrollable.ensureVisible(tester.element(history), alignment: 0.5);
        await tester.pumpAndSettle();
        await tester.tap(history);
        await tester.pumpAndSettle();
        expectNoFlutterException(tester);
        final delivery = find.text(
          language == 'fr'
              ? 'Mail accepté par le serveur'
              : 'Email accepted by the server',
        );
        tester
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position
            .jumpTo(0);
        await tester.pump();
        await tester.scrollUntilVisible(delivery, 200);
        expect(delivery, findsOneWidget);
        expect(find.textContaining('field_import.'), findsNothing);
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
}
