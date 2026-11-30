import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';

import '../core/config/env_config.dart';
import '../core/database/app_database.dart';
import '../core/logging/app_logger.dart';
import '../core/network/api_client.dart';

import 'storage_service.dart';
import 'sync_service.dart';

const _backgroundSyncUniqueName = 'mentorher-offline-sync';
const _backgroundSyncTaskName = 'mentorher.offline.sync';
const _iosBackgroundSyncIdentifier =
    'org.educateyounggirls.omundu.offline-sync';

@pragma('vm:entry-point')
void mentorHerBackgroundSyncDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();
    DartPluginRegistrant.ensureInitialized();

    final database = AppDatabase();
    try {
      final storageService = StorageService();
      final apiClient = ApiClient(
        storageService: storageService,
        baseUrl: EnvConfig.apiBaseUrl,
      );
      final syncService = SyncService(database: database, apiClient: apiClient);
      await syncService.syncWhenOnline();
      return true;
    } catch (error, stackTrace) {
      AppLogger.w('Background sync failed', error, stackTrace);
      return false;
    } finally {
      await database.close();
    }
  });
}

class BackgroundSyncService {
  const BackgroundSyncService._();

  static Future<void> initialize() async {
    if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) {
      return;
    }

    try {
      await Workmanager().initialize(mentorHerBackgroundSyncDispatcher);
      await Workmanager().registerPeriodicTask(
        Platform.isIOS
            ? _iosBackgroundSyncIdentifier
            : _backgroundSyncUniqueName,
        Platform.isIOS ? _iosBackgroundSyncIdentifier : _backgroundSyncTaskName,
        frequency: const Duration(minutes: 15),
        constraints: Constraints(networkType: NetworkType.connected),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
      );
    } catch (error, stackTrace) {
      // iOS scheduling is best effort; foreground synchronization stays active.
      AppLogger.w('Background sync scheduling unavailable', error, stackTrace);
    }
  }
}
