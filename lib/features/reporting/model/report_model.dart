/// Report Model
///
/// Matches the Django backend `/reports/mine/` and `/reports/submit/`.
/// Represents a weekly mentorship report submitted by a mentor.
library;

import 'package:easy_localization/easy_localization.dart';

class ReportSessionInputModel {
  const ReportSessionInputModel({required this.menteeId, required this.status});

  final String menteeId;
  final String status;

  Map<String, dynamic> toJson() => {'mentee_id': menteeId, 'status': status};
}

class ReportProofModel {
  const ReportProofModel({required this.id, required this.imageUrl});

  factory ReportProofModel.fromJson(Map<String, dynamic> json) =>
      ReportProofModel(
        id: json['id']?.toString() ?? '',
        imageUrl:
            json['image_url'] as String? ?? json['imageUrl'] as String? ?? '',
      );

  final String id;
  final String imageUrl;
}

class ReportSessionModel {
  const ReportSessionModel({
    required this.id,
    required this.menteeId,
    this.menteeName,
    this.menteePhotoUrl = '',
    required this.status,
  });

  factory ReportSessionModel.fromJson(
    Map<String, dynamic> json,
  ) => ReportSessionModel(
    id: json['id'] as String,
    menteeId: json['mentee'] as String? ?? json['menteeId'] as String? ?? '',
    menteeName: json['mentee_name'] as String? ?? json['menteeName'] as String?,
    menteePhotoUrl: (json['mentee_photo_url'] ?? json['menteePhotoUrl'] ?? '')
        .toString(),
    status: json['status'] as String? ?? 'PRESENT',
  );

  final String id;
  final String menteeId;
  final String? menteeName;
  final String menteePhotoUrl;
  final String status;
}

class ReportModel {
  const ReportModel({
    required this.id,
    required this.mentorId,
    this.mentorName,
    this.mentorPhotoUrl = '',
    this.week,
    this.weekStartDate,
    this.sessionsCount = 0,
    this.sessions = const [],
    this.summary,
    this.challenges,
    this.highlights,
    this.sessionModeLabel,
    this.sessionDurationLabel,
    this.notes,
    this.status = '',
    this.reviewNotes,
    this.reviewerName,
    this.proofs = const [],
    this.hasRisk = false,
    this.riskFlag,
    required this.createdAt,
  });

  factory ReportModel.fromJson(Map<String, dynamic> json) => ReportModel(
    id: json['id'] as String,
    mentorId:
        json['mentorId'] as String? ??
        json['mentor'] as String? ??
        json['author_mentor'] as String? ??
        '',
    mentorName: json['mentorName'] as String? ?? json['author_name'] as String?,
    mentorPhotoUrl:
        (json['mentorPhotoUrl'] ??
                json['mentor_photo_url'] ??
                json['author_photo_url'] ??
                '')
            .toString(),
    week: json['week'] as String?,
    weekStartDate: json['week_start_date'] != null
        ? DateTime.parse(json['week_start_date'] as String)
        : json['weekStartDate'] != null
        ? DateTime.parse(json['weekStartDate'] as String)
        : null,
    sessions:
        (json['sessions'] as List<dynamic>?)
            ?.map(
              (item) =>
                  ReportSessionModel.fromJson(item as Map<String, dynamic>),
            )
            .toList() ??
        const [],
    sessionsCount:
        json['sessionsCount'] as int? ??
        json['sessions_count'] as int? ??
        (json['sessions'] is List ? (json['sessions'] as List).length : 0),
    summary: json['summary'] as String? ?? json['notes'] as String?,
    challenges: json['challenges'] as String?,
    highlights: json['highlights'] as String?,
    sessionModeLabel:
        json['sessionModeLabel'] as String? ??
        json['session_mode_label'] as String?,
    sessionDurationLabel:
        json['sessionDurationLabel'] as String? ??
        json['session_duration_label'] as String?,
    notes: json['notes'] as String?,
    status: json['status'] as String? ?? '',
    reviewNotes:
        json['review_notes'] as String? ?? json['reviewNotes'] as String?,
    reviewerName:
        json['reviewer_name'] as String? ?? json['reviewerName'] as String?,
    proofs:
        (json['proofs'] as List<dynamic>?)
            ?.whereType<Map>()
            .map(
              (item) => ReportProofModel.fromJson(item.cast<String, dynamic>()),
            )
            .where((proof) => proof.imageUrl.isNotEmpty)
            .toList() ??
        const [],
    hasRisk: json['hasRisk'] as bool? ?? false,
    riskFlag: (json['riskFlag'] ?? json['risk_flag']) != null
        ? RiskFlagModel.fromJson(
            (json['riskFlag'] ?? json['risk_flag']) as Map<String, dynamic>,
          )
        : null,
    createdAt: _readDate(json['createdAt'] ?? json['created_at']),
  );

  /// UUID
  final String id;

  /// The mentor who submitted the report
  final String mentorId;

  /// Display name of mentor (from list response)
  final String? mentorName;

  /// Profile photo of the mentor who wrote the report.
  final String mentorPhotoUrl;

  /// ISO week string (e.g., "2025-W03")
  final String? week;

  /// Week start date for backend report records.
  final DateTime? weekStartDate;

  /// Number of mentoring sessions this week
  final int sessionsCount;

  /// Nested session attendance records returned by backend.
  final List<ReportSessionModel> sessions;

  /// Summary text
  final String? summary;

  /// Challenges encountered
  final String? challenges;

  /// Highlights / achievements
  final String? highlights;

  /// Présentiel / En ligne (API agrégé).
  final String? sessionModeLabel;

  /// Durée affichée (ex. 2h, 1h30).
  final String? sessionDurationLabel;

  /// Backend notes field.
  final String? notes;

  /// APPROVED, REJECTED, PROCESSING, FLAGGED_AUTO, …
  final String status;

  /// Reply or mention written by a sector chief or an administrator.
  final String? reviewNotes;

  /// Name of the person who answered.
  final String? reviewerName;

  /// Optional session photos.
  final List<ReportProofModel> proofs;

  /// Whether a risk flag was auto-raised
  final bool hasRisk;

  /// The risk flag detail (if any)
  final RiskFlagModel? riskFlag;

  /// Submission timestamp
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'mentorId': mentorId,
    'mentorName': mentorName,
    'week': week,
    'weekStartDate': weekStartDate?.toIso8601String(),
    'sessionsCount': sessionsCount,
    'sessions': sessions
        .map(
          (session) => {
            'id': session.id,
            'menteeId': session.menteeId,
            'menteeName': session.menteeName,
            'status': session.status,
          },
        )
        .toList(),
    'summary': summary,
    'challenges': challenges,
    'highlights': highlights,
    'notes': notes,
    'hasRisk': hasRisk,
    'createdAt': createdAt.toIso8601String(),
  };

  @override
  String toString() => 'ReportModel(id: $id, week: $week)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is ReportModel && other.id == id);

  @override
  int get hashCode => id.hashCode;
}

/// Risk Flag — auto-raised or manually created
class RiskFlagModel {
  const RiskFlagModel({
    required this.id,
    required this.reportId,
    this.mentorId,
    this.mentorName,
    this.reason,
    this.severity = RiskSeverity.medium,
    this.isResolved = false,
    this.resolvedBy,
    this.resolutionNote,
    this.resolvedAt,
    this.details,
    required this.createdAt,
  });

  factory RiskFlagModel.fromJson(Map<String, dynamic> json) => RiskFlagModel(
    id: json['id'] as String,
    reportId: json['reportId'] as String? ?? json['report'] as String? ?? '',
    mentorId: json['mentorId'] as String? ?? json['author_mentor'] as String?,
    mentorName: json['mentorName'] as String? ?? json['mentee_name'] as String?,
    reason:
        json['reason'] as String? ??
        json['risk_type'] as String? ??
        json['riskType'] as String?,
    severity: RiskSeverity.fromString(json['severity'] as String? ?? 'MEDIUM'),
    isResolved:
        json['isResolved'] as bool? ?? json['is_resolved'] as bool? ?? false,
    resolvedBy: json['resolvedBy'] as String? ?? json['resolved_by'] as String?,
    resolutionNote:
        json['resolutionNote'] as String? ??
        json['resolution_notes'] as String?,
    resolvedAt: (json['resolvedAt'] ?? json['resolved_at']) != null
        ? DateTime.parse((json['resolvedAt'] ?? json['resolved_at']) as String)
        : null,
    details: json['details'] as String?,
    createdAt: _readDate(json['createdAt'] ?? json['created_at']),
  );
  final String id;
  final String reportId;
  final String? mentorId;
  final String? mentorName;
  final String? reason;
  final RiskSeverity severity;
  final bool isResolved;
  final String? resolvedBy;
  final String? resolutionNote;
  final DateTime? resolvedAt;
  final String? details;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'reportId': reportId,
    'mentorId': mentorId,
    'reason': reason,
    'severity': severity.value,
    'isResolved': isResolved,
    'resolvedBy': resolvedBy,
    'resolutionNote': resolutionNote,
    'resolvedAt': resolvedAt?.toIso8601String(),
    'createdAt': createdAt.toIso8601String(),
  };
}

/// Risk severity levels
enum RiskSeverity {
  low('LOW'),
  medium('MEDIUM'),
  high('HIGH'),
  critical('CRITICAL');

  const RiskSeverity(this.value);

  final String value;

  String get label {
    switch (this) {
      case RiskSeverity.low:
        return tr('reporting.severity_low');
      case RiskSeverity.medium:
        return tr('reporting.severity_medium');
      case RiskSeverity.high:
        return tr('reporting.severity_high');
      case RiskSeverity.critical:
        return tr('reporting.severity_critical');
    }
  }

  static RiskSeverity fromString(String value) => RiskSeverity.values
      .firstWhere((s) => s.value == value, orElse: () => RiskSeverity.medium);
}

DateTime _readDate(dynamic value) {
  final parsed = DateTime.tryParse(value?.toString() ?? '');
  return parsed ?? DateTime.now();
}
