import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:omundu/core/database/app_database.dart';
import 'package:omundu/core/di/current_user_provider.dart';
import 'package:omundu/core/di/service_locator.dart';
import 'package:omundu/core/network/api_client.dart';
import 'package:omundu/features/auth/model/user_model.dart';
import 'package:omundu/features/supervision/supervision_cache.dart';

class _Client extends Mock implements ApiClient {}

void main() {
  testWidgets('snapshots survive offline and never cross accounts', (
    tester,
  ) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    final client = _Client();
    var offline = false;
    when(
      () => client.get<dynamic>('/reports/compliance/?missing=true'),
    ).thenAnswer((_) async {
        if (offline) {
        throw DioException(
          requestOptions: RequestOptions(),
          type: DioExceptionType.connectionError,
        );
        }
      return Response(
        data: {
          'rows': ['private row'],
        },
        requestOptions: RequestOptions(),
      );
    });
    Map<String, dynamic>? result;
    Object? failure;
    Future<void> mount(String userId) async {
      await tester.pumpWidget(
        ProviderScope(
          key: ValueKey(userId),
          overrides: [
            apiClientProvider.overrideWithValue(client),
            appDatabaseProvider.overrideWithValue(database),
            currentUserProvider.overrideWith(
              (ref) async => UserModel.empty().copyWith(id: userId),
            ),
          ],
          child: MaterialApp(
            home: Consumer(
              builder: (context, ref, _) {
                ref.watch(currentUserProvider);
                return TextButton(
                  onPressed: () async {
                    try {
                      result = await loadSupervisionSnapshot(
                        ref,
                        '/reports/compliance/?missing=true',
                      );
                    } on Object catch (error) {
                      failure = error;
                    }
                  },
                  child: const Text('Load'),
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> load() async {
      await tester.runAsync(() async {
        await tester.tap(find.text('Load'));
        await Future<void>.delayed(const Duration(milliseconds: 150));
      });
      await tester.pumpAndSettle();
    }

    await mount('account-one');
    await load();
    expect(result?['offline'], false);
    offline = true;
    await load();
    expect(result?['offline'], true);
    expect((result?['payload'] as Map)['rows'], ['private row']);
    result = null;
    await mount('account-two');
    await load();
    expect(result, isNull);
    expect(failure, isA<DioException>());
    await tester.pumpWidget(const SizedBox());
  });
}
