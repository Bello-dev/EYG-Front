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
  SyncService({
    required AppDatabase? database,
    required ApiClient apiClient,
    Connectivity? connectivity,
  }) : _database = database,
       _apiClient = apiClient,
       _connectivity = connectivity ?? Connectivity();
  final AppDatabase? _database;
  final ApiClient _apiClient;
  final Connectivity _connectivity;

  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  bool _isSyncing = false;

  /// Maximum retry count before abandoning a sync item
  static const int maxRetries = 5;

  /// Start listening for connectivity changes
  void startListening() {
    if (_database == null) return;
    _connectivitySubscription = _connectivity.onConnectivityChanged.listen((
      results,
    ) {
      if (results.any((result) => result != ConnectivityResult.none)) {
        AppLogger.i('Connectivity restored — starting sync');
        syncPendingItems();
      }
    });
  }

  /// Stop listening for connectivity changes
  void stopListening() {
    _connectivitySubscription?.cancel();
    _connectivitySubscription = null;
  }

  /// Skip offline launches without spending the queued operations' retries.
  Future<void> syncWhenOnline() async {
    try {
      final connections = await _connectivity.checkConnectivity();
      if (!connections.any((value) => value != ConnectivityResult.none)) return;
      await syncPendingItems();
    } catch (error, stackTrace) {
      AppLogger.w('Foreground sync unavailable', error, stackTrace);
    }
  }

  /// Process all pending sync items
  Future<void> syncPendingItems() async {
    final database = _database;
    if (database == null) return;
    if (_isSyncing) return;
    _isSyncing = true;

    try {
      final pending = await database.getPendingSyncItems();
      if (pending.isEmpty) {
        AppLogger.d('No pending sync items');
        return;
      }

      AppLogger.i('Syncing ${pending.length} pending items');

      for (final item in pending) {
        try {
          await _processSyncItem(item);
          await database.markSynced(item.id);
          AppLogger.d('Synced item ${item.id}: ${item.endpoint}');
        } on Exception catch (e) {
          AppLogger.w('Failed to sync item ${item.id}: $e');
          await _handleSyncFailure(item);
        }
      }

      // Clean up completed items
      await database.clearSyncedItems();
    } finally {
      _isSyncing = false;
    }
  }

  /// Process a single sync queue item
  Future<void> _processSyncItem(SyncQueueData item) async {
    final payload = jsonDecode(item.payload) as Map<String, dynamic>;
    dynamic responseData;

    switch (item.method.toUpperCase()) {
      case 'POST':
        final response = await _apiClient.post(item.endpoint, data: payload);
        responseData = response.data;
      case 'PATCH':
        final response = await _apiClient.patch(item.endpoint, data: payload);
        responseData = response.data;
      case 'PUT':
        final response = await _apiClient.put(item.endpoint, data: payload);
        responseData = response.data;
      case 'DELETE':
        await _apiClient.delete(item.endpoint);
      default:
        AppLogger.w('Unknown HTTP method: ${item.method}');
    }

    await _updateCacheFromSyncResponse(item, responseData);
  }

  Future<void> _updateCacheFromSyncResponse(
    SyncQueueData item,
    dynamic responseData,
  ) async {
    if (responseData is! Map<String, dynamic>) return;
    final now = DateTime.now();

    if (item.endpoint.contains('/section-quiz/') ||
        item.endpoint.contains('/final-quiz/')) {
      final attemptId = responseData['id']?.toString();
      final courseId = responseData['course']?.toString();
      final quizId = responseData['quiz']?.toString();
      if (attemptId == null || courseId == null || quizId == null) return;
      final normalized = Map<String, dynamic>.from(responseData);
      normalized['pending_sync'] = false;
      await _database?.upsertCachedQuizAttempt(
        CachedQuizAttemptsCompanion.insert(
          attemptId: attemptId,
          courseId: courseId,
          quizId: quizId,
          sectionId: Value(responseData['section']?.toString()),
          rawJson: jsonEncode(normalized),
          pendingSync: const Value(false),
          cachedAt: Value(now),
        ),
      );
      return;
    }

    if (item.endpoint.contains('/progress/update/') ||
        item.endpoint.contains('/save-position/') ||
        item.endpoint.contains('/progress/mark-complete/')) {
      final moduleId = responseData['module']?.toString();
      final courseId = _extractCourseId(item.endpoint);
      if (moduleId == null || courseId == null) return;
      await _database?.upsertCachedModuleProgress(
        CachedModuleProgressesCompanion.insert(
          moduleId: moduleId,
          courseId: courseId,
          rawJson: jsonEncode(responseData),
          dirty: const Value(false),
          cachedAt: Value(now),
        ),
      );
    }
  }

  String? _extractCourseId(String endpoint) {
    final match = RegExp('/training/courses/([^/]+)/').firstMatch(endpoint);
    return match?.group(1);
  }

  /// Handle sync failure — increment retry count or abandon
  Future<void> _handleSyncFailure(SyncQueueData item) async {
    final retries = item.retryCount + 1;
    if (retries >= maxRetries) {
      AppLogger.e('Abandoning sync item ${item.id} after $maxRetries retries');
      // Mark as synced to remove from queue
      await _database?.markSynced(item.id);
      return;
    }
    await _database?.markSyncRetry(item.id, retryCount: retries);
  }

  /// Add a write operation to the sync queue (for offline use)
  Future<void> enqueue({
    required String endpoint,
    required String method,
    required Map<String, dynamic> payload,
  }) async {
    final database = _database;
    if (database == null) return;
    await database.addToSyncQueue(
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
