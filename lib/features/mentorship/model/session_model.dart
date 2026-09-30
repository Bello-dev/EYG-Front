/// Session Model
///
/// Represents a mentorship session between mentor and mentee.
class SessionModel {
  /// Creates a session model
  const SessionModel({
    required this.id,
    required this.mentorId,
    required this.menteeId,
    required this.title,
    this.description,
    required this.scheduledAt,
    this.durationMinutes = 60,
    this.status = SessionStatus.scheduled,
    this.type = SessionType.virtual,
    this.meetingLink,
    this.location,
    this.notes,
    this.rating,
    this.feedback,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Creates from JSON
  factory SessionModel.fromJson(Map<String, dynamic> json) => SessionModel(
    id: json['id'] as String,
    mentorId: json['mentorId'] as String,
    menteeId: json['menteeId'] as String,
    title: json['title'] as String,
    description: json['description'] as String?,
    scheduledAt: DateTime.parse(json['scheduledAt'] as String),
    durationMinutes: json['durationMinutes'] as int? ?? 60,
    status: SessionStatus.fromString(json['status'] as String),
    type: SessionType.fromString(json['type'] as String),
    meetingLink: json['meetingLink'] as String?,
    location: json['location'] as String?,
    notes: json['notes'] as String?,
    rating: json['rating'] as int?,
    feedback: json['feedback'] as String?,
    createdAt: DateTime.parse(json['createdAt'] as String),
    updatedAt: DateTime.parse(json['updatedAt'] as String),
  );

  /// Unique session identifier
  final String id;

  /// Mentor's user ID
  final String mentorId;

  /// Mentee's user ID
  final String menteeId;

  /// Session title/topic
  final String title;

  /// Session description
  final String? description;

  /// Scheduled start time
  final DateTime scheduledAt;

  /// Session duration in minutes
  final int durationMinutes;

  /// Session status
  final SessionStatus status;

  /// Session type
  final SessionType type;

  /// Meeting link (for virtual sessions)
  final String? meetingLink;

  /// Location (for in-person sessions)
  final String? location;

  /// Session notes
  final String? notes;

  /// Session rating (after completion)
  final int? rating;

  /// Feedback from mentee
  final String? feedback;

  /// Created timestamp
  final DateTime createdAt;

  /// Last updated timestamp
  final DateTime updatedAt;

  /// Converts to JSON
  Map<String, dynamic> toJson() => {
    'id': id,
    'mentorId': mentorId,
    'menteeId': menteeId,
    'title': title,
    'description': description,
    'scheduledAt': scheduledAt.toIso8601String(),
    'durationMinutes': durationMinutes,
    'status': status.value,
    'type': type.value,
    'meetingLink': meetingLink,
    'location': location,
    'notes': notes,
    'rating': rating,
    'feedback': feedback,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  /// Get session end time
  DateTime get endTime => scheduledAt.add(Duration(minutes: durationMinutes));

  /// Check if session is upcoming
  bool get isUpcoming =>
      status == SessionStatus.scheduled && scheduledAt.isAfter(DateTime.now());

  /// Check if session is in progress
  bool get isInProgress {
    final now = DateTime.now();
    return status == SessionStatus.inProgress ||
        (status == SessionStatus.scheduled &&
            now.isAfter(scheduledAt) &&
            now.isBefore(endTime));
  }

  /// Creates a copy with optional overrides
  SessionModel copyWith({
    String? id,
    String? mentorId,
    String? menteeId,
    String? title,
    String? description,
    DateTime? scheduledAt,
    int? durationMinutes,
    SessionStatus? status,
    SessionType? type,
    String? meetingLink,
    String? location,
    String? notes,
    int? rating,
    String? feedback,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => SessionModel(
    id: id ?? this.id,
    mentorId: mentorId ?? this.mentorId,
    menteeId: menteeId ?? this.menteeId,
    title: title ?? this.title,
    description: description ?? this.description,
    scheduledAt: scheduledAt ?? this.scheduledAt,
    durationMinutes: durationMinutes ?? this.durationMinutes,
    status: status ?? this.status,
    type: type ?? this.type,
    meetingLink: meetingLink ?? this.meetingLink,
    location: location ?? this.location,
    notes: notes ?? this.notes,
    rating: rating ?? this.rating,
    feedback: feedback ?? this.feedback,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  @override
  String toString() => 'SessionModel(id: $id, title: $title, status: $status)';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SessionModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

/// Session status enumeration
enum SessionStatus {
  scheduled('scheduled'),
  inProgress('in_progress'),
  completed('completed'),
  cancelled('cancelled'),
  noShow('no_show');

  const SessionStatus(this.value);

  final String value;

  static SessionStatus fromString(String value) =>
      SessionStatus.values.firstWhere(
        (status) => status.value == value,
        orElse: () => SessionStatus.scheduled,
      );
}

/// Session type enumeration
enum SessionType {
  virtual('virtual'),
  inPerson('in_person'),
  phone('phone');

  const SessionType(this.value);

  final String value;

  static SessionType fromString(String value) => SessionType.values.firstWhere(
    (type) => type.value == value,
    orElse: () => SessionType.virtual,
  );
}
