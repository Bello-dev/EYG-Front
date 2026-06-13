import 'package:drift/drift.dart';

/// Cached authenticated user snapshot.
class CachedUsers extends Table {
  TextColumn get userId => text().named('user_id')();
  TextColumn get rawJson => text().named('raw_json')();
  DateTimeColumn get cachedAt =>
      dateTime().named('cached_at').withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {userId};
}

/// Cached LMS course summaries.
class CachedCourses extends Table {
  TextColumn get courseId => text().named('course_id')();
  TextColumn get title => text()();
  TextColumn get rawJson => text().named('raw_json')();
  DateTimeColumn get cachedAt =>
      dateTime().named('cached_at').withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {courseId};
}

/// Cached LMS course detail payloads, including sections/modules/quizzes.
class CachedCourseDetails extends Table {
  TextColumn get courseId => text().named('course_id')();
  TextColumn get rawJson => text().named('raw_json')();
  DateTimeColumn get cachedAt =>
      dateTime().named('cached_at').withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {courseId};
}

/// Cached course-level progress payloads.
class CachedCourseProgresses extends Table {
  TextColumn get courseId => text().named('course_id')();
  TextColumn get rawJson => text().named('raw_json')();
  BoolColumn get dirty => boolean().withDefault(const Constant(false))();
  DateTimeColumn get cachedAt =>
      dateTime().named('cached_at').withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {courseId};
}

/// Cached module progress records, including locally-created dirty records.
class CachedModuleProgresses extends Table {
  TextColumn get moduleId => text().named('module_id')();
  TextColumn get courseId => text().named('course_id')();
  TextColumn get rawJson => text().named('raw_json')();
  BoolColumn get dirty => boolean().withDefault(const Constant(false))();
  DateTimeColumn get cachedAt =>
      dateTime().named('cached_at').withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {moduleId};
}

/// Cached final quiz payloads.
class CachedFinalQuizzes extends Table {
  TextColumn get courseId => text().named('course_id')();
  TextColumn get rawJson => text().named('raw_json')();
  DateTimeColumn get cachedAt =>
      dateTime().named('cached_at').withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {courseId};
}

/// Cached final quiz unlock payloads.
class CachedFinalQuizUnlocks extends Table {
  TextColumn get courseId => text().named('course_id')();
  TextColumn get rawJson => text().named('raw_json')();
  DateTimeColumn get cachedAt =>
      dateTime().named('cached_at').withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {courseId};
}

/// Cached quiz attempts, including submissions pending server validation.
class CachedQuizAttempts extends Table {
  TextColumn get attemptId => text().named('attempt_id')();
  TextColumn get courseId => text().named('course_id')();
  TextColumn get quizId => text().named('quiz_id')();
  TextColumn get sectionId => text().named('section_id').nullable()();
  TextColumn get rawJson => text().named('raw_json')();
  BoolColumn get pendingSync =>
      boolean().named('pending_sync').withDefault(const Constant(false))();
  DateTimeColumn get cachedAt =>
      dateTime().named('cached_at').withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {attemptId};
}

/// Cached certificate payloads.
class CachedCertificates extends Table {
  TextColumn get certificateId => text().named('certificate_id')();
  TextColumn get rawJson => text().named('raw_json')();
  DateTimeColumn get cachedAt =>
      dateTime().named('cached_at').withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {certificateId};
}

/// App-private media cache mapping for LMS assets.
class CachedMediaAssets extends Table {
  TextColumn get moduleId => text().named('module_id')();
  TextColumn get courseId => text().named('course_id').nullable()();
  TextColumn get contentType => text().named('content_type')();
  TextColumn get remoteUrl => text().named('remote_url')();
  TextColumn get localPath => text().named('local_path')();
  TextColumn get fileHash => text().named('file_hash').nullable()();
  TextColumn get mimeType => text().named('mime_type').nullable()();
  IntColumn get byteSize =>
      integer().named('byte_size').withDefault(const Constant(0))();
  TextColumn get status => text().withDefault(const Constant('ready'))();
  DateTimeColumn get cachedAt =>
      dateTime().named('cached_at').withDefault(currentDateAndTime)();
  DateTimeColumn get lastAccessedAt =>
      dateTime().named('last_accessed_at').withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {moduleId};
}

/// Cached mentors table for offline access
class CachedMentors extends Table {
  TextColumn get mentorId => text().named('mentor_id')();
  TextColumn get displayName => text().named('display_name')();
  TextColumn get phoneNumber => text().named('phone_number').nullable()();
  TextColumn get expertise =>
      text().named('expertise').withDefault(const Constant('[]'))();
  IntColumn get yearsOfExperience =>
      integer().named('years_of_experience').withDefault(const Constant(0))();
  RealColumn get rating => real().withDefault(const Constant(0.0))();
  IntColumn get reviewCount =>
      integer().named('review_count').withDefault(const Constant(0))();
  IntColumn get sessionsCompleted =>
      integer().named('sessions_completed').withDefault(const Constant(0))();
  BoolColumn get isAvailable =>
      boolean().named('is_available').withDefault(const Constant(true))();
  TextColumn get photoUrl => text().named('photo_url').nullable()();
  TextColumn get tagline => text().nullable()();
  TextColumn get languages =>
      text().withDefault(const Constant('["English"]'))();
  TextColumn get rawJson => text().named('raw_json')();
  DateTimeColumn get cachedAt =>
      dateTime().named('cached_at').withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {mentorId};
}

/// Cached sessions table for offline access
class CachedSessions extends Table {
  TextColumn get sessionId => text().named('session_id')();
  TextColumn get mentorId => text().named('mentor_id')();
  TextColumn get menteeId => text().named('mentee_id')();
  TextColumn get title => text()();
  TextColumn get status => text().withDefault(const Constant('scheduled'))();
  DateTimeColumn get scheduledAt => dateTime().named('scheduled_at')();
  IntColumn get durationMinutes =>
      integer().named('duration_minutes').withDefault(const Constant(60))();
  TextColumn get description => text().nullable()();
  TextColumn get rawJson => text().named('raw_json')();
  DateTimeColumn get cachedAt =>
      dateTime().named('cached_at').withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {sessionId};
}

/// Cached resources table for offline access
class CachedResources extends Table {
  TextColumn get resourceId => text().named('resource_id')();
  TextColumn get title => text()();
  TextColumn get description => text().nullable()();
  TextColumn get type => text().withDefault(const Constant('article'))();
  TextColumn get category => text().withDefault(const Constant('general'))();
  TextColumn get url => text().nullable()();
  TextColumn get thumbnailUrl => text().named('thumbnail_url').nullable()();
  TextColumn get rawJson => text().named('raw_json')();
  DateTimeColumn get cachedAt =>
      dateTime().named('cached_at').withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {resourceId};
}

/// Cached messages for offline access
class CachedMessages extends Table {
  TextColumn get messageId => text().named('message_id')();
  TextColumn get conversationId => text().named('conversation_id')();
  TextColumn get senderId => text().named('sender_id')();
  TextColumn get content => text()();
  TextColumn get messageType =>
      text().named('message_type').withDefault(const Constant('text'))();
  DateTimeColumn get sentAt => dateTime().named('sent_at')();
  TextColumn get rawJson => text().named('raw_json')();
  DateTimeColumn get cachedAt =>
      dateTime().named('cached_at').withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {messageId};
}

/// Sync queue for offline-first write operations.
///
/// When the user performs a write action (book session, send message, etc.)
/// while offline, it goes into this queue and gets synced when back online.
class SyncQueue extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get endpoint => text()();
  TextColumn get method => text().withDefault(const Constant('POST'))();
  TextColumn get payload => text()();
  BoolColumn get synced => boolean().withDefault(const Constant(false))();
  IntColumn get retryCount =>
      integer().named('retry_count').withDefault(const Constant(0))();
  TextColumn get errorMessage => text().named('error_message').nullable()();
  DateTimeColumn get createdAt =>
      dateTime().named('created_at').withDefault(currentDateAndTime)();
}
