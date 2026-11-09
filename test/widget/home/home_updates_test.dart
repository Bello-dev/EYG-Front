import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:omundu/core/di/current_user_provider.dart';
import 'package:omundu/core/di/service_locator.dart';
import 'package:omundu/core/network/api_client.dart';
import 'package:omundu/features/admin/provider/admin_provider.dart';
import 'package:omundu/features/auth/model/user_model.dart';
import 'package:omundu/features/home/providers/home_provider.dart';
import 'package:omundu/features/home/widgets/admin_analytics_home.dart';
import 'package:omundu/features/home/widgets/course_daily_actions.dart';
import 'package:omundu/features/home/widgets/home_neo_styles.dart';
import 'package:omundu/features/home/widgets/role_homes.dart';
import 'package:omundu/features/trainning/model/training_models.dart';
import 'package:omundu/features/trainning/providers/training_provider.dart';
import 'package:omundu/repositories/admin_repository.dart';
import 'package:omundu/repositories/training_repository.dart';

import '../responsive_test_helper.dart';

class _Repository extends Mock implements TrainingRepository {}

class _Client extends Mock implements ApiClient {}

class _AdminRepository extends Mock implements AdminRepository {}

class _Home extends HomeNotifier {
  _Home(super.ref);
  void emit(HomeState value) => state = value;
}

class _Training extends TrainingNotifier {
  _Training(super.repository, super.ref, TrainingState initial) {
    state = initial;
  }
}

void main() {
  testWidgets('quote rotation does not reload role dashboards', (tester) async {
    final client = _Client();
    final repository = _AdminRepository();
    var requests = 0;
    late _Home home;
    when(() => client.get<dynamic>(any())).thenAnswer((call) async {
      requests++;
      return Response(
        data: <String, dynamic>{},
        requestOptions: RequestOptions(
          path: '${call.positionalArguments.first}',
        ),
      );
    });
    when(
      () => repository.getRiskFlags(statusFilter: 'pending'),
    ).thenAnswer((_) async => []);
    await pumpLocalizedApp(
      tester,
      home: const Scaffold(body: SingleChildScrollView(child: AdminHome())),
      overrides: [
        apiClientProvider.overrideWithValue(client),
        appDatabaseProvider.overrideWithValue(null),
        adminRepositoryProvider.overrideWithValue(repository),
        currentUserProvider.overrideWith(
          (ref) async => UserModel.empty().copyWith(role: UserRole.adminHq),
        ),
        homeDashboardProvider.overrideWith((ref) => home = _Home(ref)),
      ],
    );
    expect(requests, 1);
    home.emit(const HomeState(currentQuoteIndex: 1));
    await tester.pumpAndSettle();
    expect(requests, 1);
    home
      ..emit(const HomeState(isLoading: true))
      ..emit(const HomeState());
    await tester.pumpAndSettle();
    expect(requests, 2);
    expectNoFlutterException(tester);
  });
  for (final role in [
    UserRole.adminHq,
    UserRole.mentor,
    UserRole.sectorChief,
    UserRole.regionalDirector,
  ]) {
    test(
      'daily learning actions exclude completed courses and include future content for $role',
      () async {
        final repository = _Repository();
        when(repository.getCertificates).thenAnswer(
          (_) async => [
            CertificateModel(
              id: 'certificate',
              certificateNumber: 'C1',
              courseId: 'certified',
              courseTitle: 'Certified',
              status: 'GENERATED',
              createdAt: DateTime(2026),
            ),
          ],
        );
        when(() => repository.getProgress(any())).thenAnswer((
          invocation,
        ) async {
          final id = invocation.positionalArguments.first as String;
          return ProgressTrackingModel.fromJson({
            'course': id,
            'final_quiz_passed': id == 'completed',
          });
        });
        final container = ProviderContainer(
          overrides: [
            currentUserProvider.overrideWith(
              (ref) async => UserModel.empty().copyWith(role: role),
            ),
            trainingRepositoryProvider.overrideWithValue(repository),
            trainingProvider.overrideWith(
              (ref) => _Training(
                repository,
                ref,
                TrainingState(
                  courses: [
                    for (final id in ['completed', 'certified', 'new-course'])
                      CourseModel(id: id, title: id, createdAt: DateTime(2026)),
                  ],
                ),
              ),
            ),
          ],
        );
        addTearDown(container.dispose);
        await container.read(currentUserProvider.future);
        final actions = await container.read(courseDailyActionsProvider.future);
        expect(actions.map((item) => item.course.id), ['new-course']);
        verifyNever(() => repository.getProgress('certified'));
      },
    );
  }

  for (final width in [320.0, 768.0, 1440.0]) {
    for (final language in ['fr', 'en']) {
      testWidgets('analytics KPI labels are complete $language at $width', (
        tester,
      ) async {
        await pumpLocalizedApp(
          tester,
          locale: Locale(language),
          size: Size(width, 1000),
          home: MediaQuery(
            data: MediaQueryData(
              size: Size(width, 1000),
              textScaler: const TextScaler.linear(2),
            ),
            child: const Scaffold(body: AdminHqAnalyticsHome()),
          ),
          overrides: [
            mentorRankingProvider.overrideWith(
              (ref, period) async => {'rows': [], 'total': 0},
            ),
            hqV2AnalyticsProvider.overrideWith(
              (ref) async => {
                'kpis': [
                  {
                    'label': 'Taux de réussite à l’examen',
                    'value': '18',
                    'trend': '18 examens réussis sur 20 tentatives',
                  },
                ],
              },
            ),
          ],
        );
        expect(
          find.text('18 examens réussis sur 20 tentatives'),
          findsOneWidget,
        );
        expectNoFlutterException(tester);
        await tester.pumpWidget(const SizedBox());
      });
    }
  }

  testWidgets(
    'home sections reflow into columns without stretching every card',
    (tester) async {
      await pumpLocalizedApp(
        tester,
        size: const Size(1440, 1000),
        home: const Scaffold(
          body: HomeSectionLayout(
            children: [
              SizedBox(height: 14),
              ColoredBox(
                key: Key('first'),
                color: Colors.blue,
                child: SizedBox(height: 160),
              ),
              SizedBox(height: 14),
              ColoredBox(
                key: Key('second'),
                color: Colors.green,
                child: SizedBox(height: 160),
              ),
            ],
          ),
        ),
      );
      expect(
        tester.getRect(find.byKey(const Key('first'))).top,
        tester.getRect(find.byKey(const Key('second'))).top,
      );
      expect(
        tester.getSize(find.byKey(const Key('first'))).width,
        lessThan(800),
      );
      expectNoFlutterException(tester);
    },
  );
}
