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
@DriftDatabase(
  tables: [
    CachedUsers,
    CachedCourses,
    CachedCourseDetails,
    CachedCourseProgresses,
    CachedModuleProgresses,
    CachedFinalQuizzes,
    CachedFinalQuizUnlocks,
    CachedQuizAttempts,
    CachedCertificates,
    CachedMediaAssets,
    CachedMentors,
    CachedSessions,
    CachedResources,
    CachedMessages,
    SyncQueue,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// For testing
  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(cachedUsers);
        await m.createTable(cachedCourses);
        await m.createTable(cachedCourseDetails);
        await m.createTable(cachedCourseProgresses);
        await m.createTable(cachedModuleProgresses);
        await m.createTable(cachedFinalQuizzes);
        await m.createTable(cachedFinalQuizUnlocks);
        await m.createTable(cachedQuizAttempts);
        await m.createTable(cachedCertificates);
        await m.createTable(cachedMediaAssets);
      }
    },
  );

  // ============================================
  // USER OPERATIONS
  // ============================================

  Future<CachedUser?> getCachedUser(String userId) => (select(
    cachedUsers,
  )..where((u) => u.userId.equals(userId))).getSingleOrNull();

  Future<CachedUser?> getLatestCachedUser() => (select(
    cachedUsers,
  )..orderBy([(u) => OrderingTerm.desc(u.cachedAt)])).getSingleOrNull();

  Future<void> upsertCachedUser(CachedUsersCompanion user) =>
      into(cachedUsers).insertOnConflictUpdate(user);

  // ============================================
  // TRAINING CACHE OPERATIONS
  // ============================================

  Future<List<CachedCourse>> getCachedCourses() => (select(
    cachedCourses,
  )..orderBy([(c) => OrderingTerm.asc(c.title)])).get();

  Future<void> replaceCachedCourses(List<CachedCoursesCompanion> courses) =>
      transaction(() async {
        await delete(cachedCourses).go();
        await batch((b) {
          b.insertAll(cachedCourses, courses);
        });
      });

  Future<CachedCourseDetail?> getCachedCourseDetail(String courseId) => (select(
    cachedCourseDetails,
  )..where((course) => course.courseId.equals(courseId))).getSingleOrNull();

  Future<void> upsertCachedCourseDetail(CachedCourseDetailsCompanion detail) =>
      into(cachedCourseDetails).insertOnConflictUpdate(detail);

  Future<CachedCourseProgressesData?> getCachedCourseProgress(
    String courseId,
  ) => (select(
    cachedCourseProgresses,
  )..where((progress) => progress.courseId.equals(courseId))).getSingleOrNull();

  Future<void> upsertCachedCourseProgress(
    CachedCourseProgressesCompanion progress,
  ) => into(cachedCourseProgresses).insertOnConflictUpdate(progress);

  Future<List<CachedModuleProgressesData>> getCachedModuleProgresses(
    String courseId,
  ) => (select(
    cachedModuleProgresses,
  )..where((progress) => progress.courseId.equals(courseId))).get();

  Future<CachedModuleProgressesData?> getCachedModuleProgress(
    String moduleId,
  ) => (select(
    cachedModuleProgresses,
  )..where((progress) => progress.moduleId.equals(moduleId))).getSingleOrNull();

  Future<void> upsertCachedModuleProgress(
    CachedModuleProgressesCompanion progress,
  ) => into(cachedModuleProgresses).insertOnConflictUpdate(progress);

  Future<void> replaceCachedModuleProgresses(
    String courseId,
    List<CachedModuleProgressesCompanion> progresses,
  ) => transaction(() async {
    await (delete(
      cachedModuleProgresses,
    )..where((progress) => progress.courseId.equals(courseId))).go();
    await batch((b) {
      b.insertAll(cachedModuleProgresses, progresses);
    });
  });

  Future<CachedFinalQuizze?> getCachedFinalQuiz(String courseId) => (select(
    cachedFinalQuizzes,
  )..where((quiz) => quiz.courseId.equals(courseId))).getSingleOrNull();

  Future<void> upsertCachedFinalQuiz(CachedFinalQuizzesCompanion quiz) =>
      into(cachedFinalQuizzes).insertOnConflictUpdate(quiz);

  Future<CachedFinalQuizUnlock?> getCachedFinalQuizUnlock(String courseId) =>
      (select(
        cachedFinalQuizUnlocks,
      )..where((unlock) => unlock.courseId.equals(courseId))).getSingleOrNull();

  Future<void> upsertCachedFinalQuizUnlock(
    CachedFinalQuizUnlocksCompanion unlock,
  ) => into(cachedFinalQuizUnlocks).insertOnConflictUpdate(unlock);

  Future<List<CachedQuizAttempt>> getCachedQuizAttempts(String courseId) =>
      (select(cachedQuizAttempts)
            ..where((attempt) => attempt.courseId.equals(courseId))
            ..orderBy([(attempt) => OrderingTerm.desc(attempt.cachedAt)]))
          .get();

  Future<CachedQuizAttempt?> getLatestCachedQuizAttempt({
    required String courseId,
    String? sectionId,
  }) {
    final query = select(cachedQuizAttempts)
      ..where((attempt) => attempt.courseId.equals(courseId))
      ..orderBy([(attempt) => OrderingTerm.desc(attempt.cachedAt)]);
    if (sectionId != null) {
      query.where((attempt) => attempt.sectionId.equals(sectionId));
    }
    query.limit(1);
    return query.getSingleOrNull();
  }

  Future<void> upsertCachedQuizAttempt(CachedQuizAttemptsCompanion attempt) =>
      into(cachedQuizAttempts).insertOnConflictUpdate(attempt);

  Future<List<CachedCertificate>> getCachedCertificates() => (select(
    cachedCertificates,
  )..orderBy([(cert) => OrderingTerm.desc(cert.cachedAt)])).get();

  Future<void> replaceCachedCertificates(
    List<CachedCertificatesCompanion> certificates,
  ) => transaction(() async {
    await delete(cachedCertificates).go();
    await batch((b) {
      b.insertAll(cachedCertificates, certificates);
    });
  });

  // ============================================
  // MEDIA CACHE OPERATIONS
  // ============================================

  Future<CachedMediaAsset?> getCachedMediaAsset(String moduleId) => (select(
    cachedMediaAssets,
  )..where((asset) => asset.moduleId.equals(moduleId))).getSingleOrNull();

  Future<void> upsertCachedMediaAsset(CachedMediaAssetsCompanion asset) =>
      into(cachedMediaAssets).insertOnConflictUpdate(asset);

  // ============================================
  // MENTOR OPERATIONS
  // ============================================

  /// Get all cached mentors
  Future<List<CachedMentor>> getAllMentors() => select(cachedMentors).get();

  /// Get mentor by ID
  Future<CachedMentor?> getMentorById(String id) => (select(
    cachedMentors,
  )..where((m) => m.mentorId.equals(id))).getSingleOrNull();

  /// Upsert a mentor (insert or update)
  Future<void> upsertMentor(CachedMentorsCompanion mentor) =>
      into(cachedMentors).insertOnConflictUpdate(mentor);

  /// Upsert multiple mentors in a batch
  Future<void> upsertMentors(List<CachedMentorsCompanion> mentors) =>
      batch((b) {
        for (final mentor in mentors) {
          b.insert(cachedMentors, mentor, onConflict: DoUpdate((_) => mentor));
        }
      });

  /// Clear all cached mentors
  Future<int> clearMentors() => delete(cachedMentors).go();

  // ============================================
  // SESSION OPERATIONS
  // ============================================

  /// Get all cached sessions
  Future<List<CachedSession>> getAllSessions() => select(cachedSessions).get();

  /// Get sessions by status
  Future<List<CachedSession>> getSessionsByStatus(String status) =>
      (select(cachedSessions)..where((s) => s.status.equals(status))).get();

  /// Upsert a session
  Future<void> upsertSession(CachedSessionsCompanion session) =>
      into(cachedSessions).insertOnConflictUpdate(session);

  /// Clear all cached sessions
  Future<int> clearSessions() => delete(cachedSessions).go();

  // ============================================
  // RESOURCE OPERATIONS
  // ============================================

  /// Get all cached resources
  Future<List<CachedResource>> getAllResources() =>
      select(cachedResources).get();

  /// Get resources by category
  Future<List<CachedResource>> getResourcesByCategory(String category) =>
      (select(
        cachedResources,
      )..where((r) => r.category.equals(category))).get();

  /// Upsert a resource
  Future<void> upsertResource(CachedResourcesCompanion resource) =>
      into(cachedResources).insertOnConflictUpdate(resource);

  /// Clear all cached resources
  Future<int> clearResources() => delete(cachedResources).go();

  // ============================================
  // SYNC QUEUE OPERATIONS
  // ============================================

  /// Get all pending sync items
  Future<List<SyncQueueData>> getPendingSyncItems() =>
      (select(syncQueue)
            ..where((s) => s.synced.equals(false))
            ..orderBy([(s) => OrderingTerm.asc(s.createdAt)]))
          .get();

  /// Add an item to the sync queue
  Future<int> addToSyncQueue(SyncQueueCompanion entry) =>
      into(syncQueue).insert(entry);

  /// Mark a sync item as synced
  Future<bool> markSynced(int id) =>
      (update(syncQueue)..where((s) => s.id.equals(id)))
          .write(const SyncQueueCompanion(synced: Value(true)))
          .then((rows) => rows > 0);

  /// Persist sync retry metadata after a failed attempt.
  Future<bool> markSyncRetry(
    int id, {
    required int retryCount,
    String? error,
  }) => (update(syncQueue)..where((s) => s.id.equals(id)))
      .write(
        SyncQueueCompanion(
          retryCount: Value(retryCount),
          errorMessage: Value(error),
        ),
      )
      .then((rows) => rows > 0);

  /// Clear all synced items
  Future<int> clearSyncedItems() =>
      (delete(syncQueue)..where((s) => s.synced.equals(true))).go();

  /// Clear entire database (for logout)
  Future<void> clearAllData() async {
    await delete(cachedUsers).go();
    await delete(cachedCourses).go();
    await delete(cachedCourseDetails).go();
    await delete(cachedCourseProgresses).go();
    await delete(cachedModuleProgresses).go();
    await delete(cachedFinalQuizzes).go();
    await delete(cachedFinalQuizUnlocks).go();
    await delete(cachedQuizAttempts).go();
    await delete(cachedCertificates).go();
    await delete(cachedMediaAssets).go();
    await delete(cachedMentors).go();
    await delete(cachedSessions).go();
    await delete(cachedResources).go();
    await delete(cachedMessages).go();
    await delete(syncQueue).go();
  }
}

LazyDatabase _openConnection() => LazyDatabase(() async {
  final dbFolder = await getApplicationDocumentsDirectory();
  final file = File(p.join(dbFolder.path, 'mentorher.sqlite'));
  return NativeDatabase.createInBackground(file);
});
