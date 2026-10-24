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
  testWidgets(
    'next and previous load different rows and recover after failure',
    (tester) async {
      final client = _Client();
      Map<String, dynamic> job(int page) => {
        'id': 'job',
        'filename': 'pages.xlsx',
        'status': 'READY',
        'total': 100,
        'invalid': 0,
        'processed': 0,
        'failed': 0,
        'row_count': 100,
        'page': page,
        'preview': [
          {
            'number': page * 50 + 2,
            'status': 'VALID',
            'data': {
              'prenom': page == 0 ? 'FirstPagePerson' : 'SecondPagePerson',
            },
          },
        ],
      };
      when(() => client.get<List<dynamic>>('/admin/imports/')).thenAnswer(
        (_) async => Response(data: [job(0)], requestOptions: RequestOptions()),
      );
      when(
        () => client.get<Map<String, dynamic>>(
          '/admin/imports/job/?page=0&status=',
        ),
      ).thenAnswer(
        (_) async => Response(data: job(0), requestOptions: RequestOptions()),
      );
      var fail = true;
      when(
        () => client.get<Map<String, dynamic>>(
          '/admin/imports/job/?page=1&status=',
        ),
      ).thenAnswer((_) async {
        if (fail) throw Exception('offline');
        return Response(data: job(1), requestOptions: RequestOptions());
      });
      await pumpLocalizedApp(
        tester,
        size: const Size(960, 1800),
        home: const HqImportsView(),
        overrides: [
          apiClientProvider.overrideWithValue(client),
          currentUserProvider.overrideWith(
            (ref) async => UserModel.empty().copyWith(role: UserRole.adminHq),
          ),
          adminCoursesProvider((
            search: '',
            status: 'published',
          )).overrideWith((ref) async => []),
        ],
      );
      await tester.tap(find.text('All results and corrections'));
      await tester.pumpAndSettle();
      final next = find.byKey(const ValueKey('import-next-page'));
      final previous = find.byKey(const ValueKey('import-previous-page'));
      expect(find.textContaining('FirstPagePerson'), findsOneWidget);
      expect(tester.widget<TextButton>(previous).onPressed, isNull);
      await tester.ensureVisible(next);
      await tester.runAsync(() async {
        await tester.tap(next);
        await Future<void>.delayed(const Duration(milliseconds: 30));
      });
      await tester.pumpAndSettle();
      expect(find.textContaining('FirstPagePerson'), findsOneWidget);
      expect(find.text('1 / 2'), findsOneWidget);
      fail = false;
      await tester.runAsync(() async {
        await tester.tap(next);
        await Future<void>.delayed(const Duration(milliseconds: 30));
      });
      await tester.pumpAndSettle();
      expect(find.textContaining('SecondPagePerson'), findsOneWidget);
      expect(find.textContaining('FirstPagePerson'), findsNothing);
      expect(find.text('2 / 2'), findsOneWidget);
      expect(tester.widget<TextButton>(next).onPressed, isNull);
      await tester.runAsync(() async {
        await tester.tap(previous);
        await Future<void>.delayed(const Duration(milliseconds: 30));
      });
      await tester.pumpAndSettle();
      expect(find.textContaining('FirstPagePerson'), findsOneWidget);
      expect(find.text('1 / 2'), findsOneWidget);
      expectNoFlutterException(tester);
      await tester.pumpWidget(const SizedBox());
    },
  );
  for (final language in ['en', 'fr']) {
    for (final width in [320.0, 768.0, 1440.0]) {
      testWidgets('imports $language at $width with large text', (
        tester,
      ) async {
        final client = _Client();
        final job = <String, dynamic>{
          'id': 'job',
          'filename': 'participants.xlsx',
          'status': 'FINISHED',
          'total': 1,
          'invalid': 0,
          'processed': 1,
          'failed': 0,
          'recent': [
            {
              'number': 2,
              'data': {'prenom': 'Awa', 'nom': 'Example'},
              'status': 'DONE',
              'error': '',
              'delivery_status': 'ACCEPTED',
            },
          ],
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
          () => client.get<Map<String, dynamic>>(
            '/admin/imports/job/?page=0&status=',
          ),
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
        await tester.scrollUntilVisible(find.text('participants.xlsx'), 250);
        expect(find.text('participants.xlsx'), findsOneWidget);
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
