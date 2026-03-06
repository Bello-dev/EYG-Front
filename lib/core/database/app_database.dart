import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'tables.dart';

part 'app_database.g.dart';

/// Main application database using Drift.
///
/// Provides offline-first caching for mentors, sessions, resources,
/// and user data. Syncs with the Django backend when online.
@DriftDatabase(tables: [
  CachedMentors,
  CachedSessions,
  CachedResources,
  CachedMessages,
  SyncQueue,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// For testing
  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (m) async {
        await m.createAll();
      },
      onUpgrade: (m, from, to) async {
        // Handle future schema migrations here
      },
    );
  }

  // ============================================
  // MENTOR OPERATIONS
  // ============================================

  /// Get all cached mentors
  Future<List<CachedMentor>> getAllMentors() => select(cachedMentors).get();

  /// Get mentor by ID
  Future<CachedMentor?> getMentorById(String id) {
    return (select(cachedMentors)..where((m) => m.mentorId.equals(id)))
        .getSingleOrNull();
  }

  /// Upsert a mentor (insert or update)
  Future<void> upsertMentor(CachedMentorsCompanion mentor) {
    return into(cachedMentors).insertOnConflictUpdate(mentor);
  }

  /// Upsert multiple mentors in a batch
  Future<void> upsertMentors(List<CachedMentorsCompanion> mentors) {
    return batch((b) {
      for (final mentor in mentors) {
        b.insert(cachedMentors, mentor, onConflict: DoUpdate((_) => mentor));
      }
    });
  }

  /// Clear all cached mentors
  Future<int> clearMentors() => delete(cachedMentors).go();

  // ============================================
  // SESSION OPERATIONS
  // ============================================

  /// Get all cached sessions
  Future<List<CachedSession>> getAllSessions() => select(cachedSessions).get();

  /// Get sessions by status
  Future<List<CachedSession>> getSessionsByStatus(String status) {
    return (select(cachedSessions)..where((s) => s.status.equals(status)))
        .get();
  }

  /// Upsert a session
  Future<void> upsertSession(CachedSessionsCompanion session) {
    return into(cachedSessions).insertOnConflictUpdate(session);
  }

  /// Clear all cached sessions
  Future<int> clearSessions() => delete(cachedSessions).go();

  // ============================================
  // RESOURCE OPERATIONS
  // ============================================

  /// Get all cached resources
  Future<List<CachedResource>> getAllResources() =>
      select(cachedResources).get();

  /// Get resources by category
  Future<List<CachedResource>> getResourcesByCategory(String category) {
    return (select(cachedResources)
          ..where((r) => r.category.equals(category)))
        .get();
  }

  /// Upsert a resource
  Future<void> upsertResource(CachedResourcesCompanion resource) {
    return into(cachedResources).insertOnConflictUpdate(resource);
  }

  /// Clear all cached resources
  Future<int> clearResources() => delete(cachedResources).go();

  // ============================================
  // SYNC QUEUE OPERATIONS
  // ============================================

  /// Get all pending sync items
  Future<List<SyncQueueData>> getPendingSyncItems() {
    return (select(syncQueue)
          ..where((s) => s.synced.equals(false))
          ..orderBy([
            (s) => OrderingTerm.asc(s.createdAt),
          ]))
        .get();
  }

  /// Add an item to the sync queue
  Future<int> addToSyncQueue(SyncQueueCompanion entry) {
    return into(syncQueue).insert(entry);
  }

  /// Mark a sync item as synced
  Future<bool> markSynced(int id) {
    return (update(syncQueue)..where((s) => s.id.equals(id)))
        .write(SyncQueueCompanion(synced: const Value(true)))
        .then((rows) => rows > 0);
  }

  /// Clear all synced items
  Future<int> clearSyncedItems() {
    return (delete(syncQueue)..where((s) => s.synced.equals(true))).go();
  }

  /// Clear entire database (for logout)
  Future<void> clearAllData() async {
    await delete(cachedMentors).go();
    await delete(cachedSessions).go();
    await delete(cachedResources).go();
    await delete(cachedMessages).go();
    await delete(syncQueue).go();
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'mentorher.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
