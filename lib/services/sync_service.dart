import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:drift/drift.dart' show Value;

import '../../core/database/app_database.dart';
import '../../core/logging/app_logger.dart';
import '../../core/network/api_client.dart';

/// Sync Service
///
/// Manages offline-first sync: processes the sync queue when connectivity
/// is restored. Listens for connectivity changes and automatically retries
/// pending operations.
class SyncService {
  final AppDatabase _database;
  final ApiClient _apiClient;
  final Connectivity _connectivity;

  StreamSubscription<ConnectivityResult>? _connectivitySubscription;
  bool _isSyncing = false;

  /// Maximum retry count before abandoning a sync item
  static const int maxRetries = 5;

  SyncService({
    required AppDatabase database,
    required ApiClient apiClient,
    Connectivity? connectivity,
  })  : _database = database,
        _apiClient = apiClient,
        _connectivity = connectivity ?? Connectivity();

  /// Start listening for connectivity changes
  void startListening() {
    _connectivitySubscription = _connectivity.onConnectivityChanged.listen(
      (result) {
        if (result != ConnectivityResult.none) {
          AppLogger.i('Connectivity restored — starting sync');
          syncPendingItems();
        }
      },
    );
  }

  /// Stop listening for connectivity changes
  void stopListening() {
    _connectivitySubscription?.cancel();
    _connectivitySubscription = null;
  }

  /// Process all pending sync items
  Future<void> syncPendingItems() async {
    if (_isSyncing) return;
    _isSyncing = true;

    try {
      final pending = await _database.getPendingSyncItems();
      if (pending.isEmpty) {
        AppLogger.d('No pending sync items');
        return;
      }

      AppLogger.i('Syncing ${pending.length} pending items');

      for (final item in pending) {
        try {
          await _processSyncItem(item);
          await _database.markSynced(item.id);
          AppLogger.d('Synced item ${item.id}: ${item.endpoint}');
        } on Exception catch (e) {
          AppLogger.w('Failed to sync item ${item.id}: $e');
          await _handleSyncFailure(item);
        }
      }

      // Clean up completed items
      await _database.clearSyncedItems();
    } finally {
      _isSyncing = false;
    }
  }

  /// Process a single sync queue item
  Future<void> _processSyncItem(SyncQueueData item) async {
    final payload = jsonDecode(item.payload) as Map<String, dynamic>;

    switch (item.method.toUpperCase()) {
      case 'POST':
        await _apiClient.post(item.endpoint, data: payload);
      case 'PATCH':
        await _apiClient.patch(item.endpoint, data: payload);
      case 'PUT':
        await _apiClient.put(item.endpoint, data: payload);
      case 'DELETE':
        await _apiClient.delete(item.endpoint);
      default:
        AppLogger.w('Unknown HTTP method: ${item.method}');
    }
  }

  /// Handle sync failure — increment retry count or abandon
  Future<void> _handleSyncFailure(SyncQueueData item) async {
    final retries = item.retryCount + 1;
    if (retries >= maxRetries) {
      AppLogger.e(
        'Abandoning sync item ${item.id} after $maxRetries retries',
      );
      // Mark as synced to remove from queue
      await _database.markSynced(item.id);
    }
    // Note: retryCount update would require a dedicated method
    // in AppDatabase — left as a TODO for schema v2
  }

  /// Add a write operation to the sync queue (for offline use)
  Future<void> enqueue({
    required String endpoint,
    required String method,
    required Map<String, dynamic> payload,
  }) async {
    await _database.addToSyncQueue(
      SyncQueueCompanion.insert(
        endpoint: endpoint,
        method: Value(method),
        payload: jsonEncode(payload),
      ),
    );
    AppLogger.d('Enqueued sync: $method $endpoint');
  }

  /// Dispose of resources
  void dispose() {
    stopListening();
  }
}
