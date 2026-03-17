/// Report Model
///
/// Matches the Django backend `/reports/mine/` and `/reports/submit/`.
/// Represents a weekly mentorship report submitted by a mentor.
class ReportModel {
  /// UUID
  final String id;

  /// The mentor who submitted the report
  final String mentorId;

  /// Display name of mentor (from list response)
  final String? mentorName;

  /// ISO week string (e.g., "2025-W03")
  final String? week;

  /// Number of mentoring sessions this week
  final int sessionsCount;

  /// Summary text
  final String? summary;

  /// Challenges encountered
  final String? challenges;

  /// Highlights / achievements
  final String? highlights;

  /// Whether a risk flag was auto-raised
  final bool hasRisk;

  /// The risk flag detail (if any)
  final RiskFlagModel? riskFlag;

  /// Submission timestamp
  final DateTime createdAt;

  const ReportModel({
    required this.id,
    required this.mentorId,
    this.mentorName,
    this.week,
    this.sessionsCount = 0,
    this.summary,
    this.challenges,
    this.highlights,
    this.hasRisk = false,
    this.riskFlag,
    required this.createdAt,
  });

  factory ReportModel.fromJson(Map<String, dynamic> json) {
    return ReportModel(
      id: json['id'] as String,
      mentorId: json['mentorId'] as String? ??
          json['mentor'] as String? ??
          '',
      mentorName: json['mentorName'] as String?,
      week: json['week'] as String?,
      sessionsCount: json['sessionsCount'] as int? ?? 0,
      summary: json['summary'] as String?,
      challenges: json['challenges'] as String?,
      highlights: json['highlights'] as String?,
      hasRisk: json['hasRisk'] as bool? ?? false,
      riskFlag: json['riskFlag'] != null
          ? RiskFlagModel.fromJson(json['riskFlag'] as Map<String, dynamic>)
          : null,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'mentorId': mentorId,
        'mentorName': mentorName,
        'week': week,
        'sessionsCount': sessionsCount,
        'summary': summary,
        'challenges': challenges,
        'highlights': highlights,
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
  final DateTime createdAt;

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
    required this.createdAt,
  });

  factory RiskFlagModel.fromJson(Map<String, dynamic> json) {
    return RiskFlagModel(
      id: json['id'] as String,
      reportId: json['reportId'] as String? ??
          json['report'] as String? ??
          '',
      mentorId: json['mentorId'] as String?,
      mentorName: json['mentorName'] as String?,
      reason: json['reason'] as String?,
      severity: RiskSeverity.fromString(
        json['severity'] as String? ?? 'MEDIUM',
      ),
      isResolved: json['isResolved'] as bool? ?? false,
      resolvedBy: json['resolvedBy'] as String?,
      resolutionNote: json['resolutionNote'] as String?,
      resolvedAt: json['resolvedAt'] != null
          ? DateTime.parse(json['resolvedAt'] as String)
          : null,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
    );
  }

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

  final String value;
  const RiskSeverity(this.value);

  String get label {
    switch (this) {
      case RiskSeverity.low:
        return 'Low';
      case RiskSeverity.medium:
        return 'Medium';
      case RiskSeverity.high:
        return 'High';
      case RiskSeverity.critical:
        return 'Critical';
    }
  }

  static RiskSeverity fromString(String value) {
    return RiskSeverity.values.firstWhere(
      (s) => s.value == value,
      orElse: () => RiskSeverity.medium,
    );
  }
}
