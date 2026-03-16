import 'package:drift/drift.dart';

/// Cached mentors table for offline access
class CachedMentors extends Table {
  TextColumn get mentorId => text().named('mentor_id')();
  TextColumn get displayName => text().named('display_name')();
  TextColumn get phoneNumber => text().named('phone_number').nullable()();
  TextColumn get expertise => text().named('expertise').withDefault(const Constant('[]'))();
  IntColumn get yearsOfExperience => integer().named('years_of_experience').withDefault(const Constant(0))();
  RealColumn get rating => real().withDefault(const Constant(0.0))();
  IntColumn get reviewCount => integer().named('review_count').withDefault(const Constant(0))();
  IntColumn get sessionsCompleted => integer().named('sessions_completed').withDefault(const Constant(0))();
  BoolColumn get isAvailable => boolean().named('is_available').withDefault(const Constant(true))();
  TextColumn get photoUrl => text().named('photo_url').nullable()();
  TextColumn get tagline => text().nullable()();
  TextColumn get languages => text().withDefault(const Constant('["English"]'))();
  TextColumn get rawJson => text().named('raw_json')();
  DateTimeColumn get cachedAt => dateTime().named('cached_at').withDefault(currentDateAndTime)();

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
  IntColumn get durationMinutes => integer().named('duration_minutes').withDefault(const Constant(60))();
  TextColumn get description => text().nullable()();
  TextColumn get rawJson => text().named('raw_json')();
  DateTimeColumn get cachedAt => dateTime().named('cached_at').withDefault(currentDateAndTime)();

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
  DateTimeColumn get cachedAt => dateTime().named('cached_at').withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {resourceId};
}

/// Cached messages for offline access
class CachedMessages extends Table {
  TextColumn get messageId => text().named('message_id')();
  TextColumn get conversationId => text().named('conversation_id')();
  TextColumn get senderId => text().named('sender_id')();
  TextColumn get content => text()();
  TextColumn get messageType => text().named('message_type').withDefault(const Constant('text'))();
  DateTimeColumn get sentAt => dateTime().named('sent_at')();
  TextColumn get rawJson => text().named('raw_json')();
  DateTimeColumn get cachedAt => dateTime().named('cached_at').withDefault(currentDateAndTime)();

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
  IntColumn get retryCount => integer().named('retry_count').withDefault(const Constant(0))();
  TextColumn get errorMessage => text().named('error_message').nullable()();
  DateTimeColumn get createdAt => dateTime().named('created_at').withDefault(currentDateAndTime)();
}
