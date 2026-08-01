import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../repositories/core_repository.dart';
import '../../services/storage_service.dart';
import '../config/env_config.dart';
import '../constants/app_constants.dart';
import '../logging/app_logger.dart';
import '../models/core_models.dart';
import '../network/api_client.dart';

/// Checks for mandatory app updates via POST /version/check/.
class VersionCheckService {
  VersionCheckService._();

  static final ValueNotifier<VersionCheckResult?> pendingUpdate = ValueNotifier(
    null,
  );

  static Future<void> checkForUpdates([
    String currentVersion = AppConstants.appVersion,
  ]) async {
    if (kIsWeb) return;

    try {
      final storage = StorageService();
      final client = ApiClient(
        storageService: storage,
        baseUrl: EnvConfig.apiBaseUrl,
        enableLogging: EnvConfig.enableLogging,
      );
      final repo = CoreRepository(apiClient: client);
      final result = await repo.checkVersion(currentVersion);
      if (result.updateRequired) {
        pendingUpdate.value = result;
        AppLogger.i('Mandatory update required: ${result.latestVersion}');
      }
    } catch (e) {
      AppLogger.d('Version check skipped: $e');
    }
  }
}

/// Overlay that prompts the user when a mandatory update is required.
class VersionUpdateGate extends StatelessWidget {
  const VersionUpdateGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<VersionCheckResult?>(
        valueListenable: VersionCheckService.pendingUpdate,
        builder: (context, update, child) {
          if (update == null) return child ?? const SizedBox.shrink();
          return Stack(
            children: [
              ?child,
              ModalBarrier(
                dismissible: false,
                color: Colors.black.withValues(alpha: 0.55),
              ),
              Center(
                child: Card(
                  margin: const EdgeInsets.all(24),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.system_update_alt, size: 48),
                        const SizedBox(height: 16),
                        Text(
                          update.message ?? 'A new version is available.',
                          textAlign: TextAlign.center,
                        ),
                        if (update.latestVersion != null) ...[
                          const SizedBox(height: 8),
                          Text('Version ${update.latestVersion}'),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
        child: child,
      );
}
