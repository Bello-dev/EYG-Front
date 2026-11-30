import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:omundu/core/database/app_database.dart';
import 'package:omundu/core/network/api_client.dart';
import 'package:omundu/services/sync_service.dart';

class _Connectivity extends Mock implements Connectivity {}

class _Database extends Mock implements AppDatabase {}

class _Client extends Mock implements ApiClient {}

void main() {
  test(
    'offline resume leaves queued operations and retry counts untouched',
    () async {
      final connectivity = _Connectivity();
      final database = _Database();
      when(
        connectivity.checkConnectivity,
      ).thenAnswer((_) async => [ConnectivityResult.none]);
      await SyncService(
        database: database,
        apiClient: _Client(),
        connectivity: connectivity,
      ).syncWhenOnline();
      verifyNever(database.getPendingSyncItems);
    },
  );

  test('online resume processes the existing queue', () async {
    final connectivity = _Connectivity();
    final database = _Database();
    when(
      connectivity.checkConnectivity,
    ).thenAnswer((_) async => [ConnectivityResult.wifi]);
    when(database.getPendingSyncItems).thenAnswer((_) async => []);
    await SyncService(
      database: database,
      apiClient: _Client(),
      connectivity: connectivity,
    ).syncWhenOnline();
    verify(database.getPendingSyncItems).called(1);
  });
}
