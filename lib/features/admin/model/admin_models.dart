/// Dashboard data models for admin/staff views

// ===================================================================
// WEEK OVERVIEW
// ===================================================================

class WeekOverviewModel {
  final DateTime weekStartDate;
  final DateTime weekEndDate;
  final ReportsStatsModel reports;
  final SessionsStatsModel sessions;
  final RisksStatsModel risks;

  WeekOverviewModel({
    required this.weekStartDate,
    required this.weekEndDate,
    required this.reports,
    required this.sessions,
    required this.risks,
  });

  factory WeekOverviewModel.fromJson(Map<String, dynamic> json) {
    return WeekOverviewModel(
      weekStartDate: DateTime.parse(json['week_start_date']),
      weekEndDate: DateTime.parse(json['week_end']),
      reports: ReportsStatsModel.fromJson(json['reports']),
      sessions: SessionsStatsModel.fromJson(json['sessions']),
      risks: RisksStatsModel.fromJson(json['risks']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'week_start_date': weekStartDate.toIso8601String(),
      'week_end': weekEndDate.toIso8601String(),
      'reports': reports.toJson(),
      'sessions': sessions.toJson(),
      'risks': risks.toJson(),
    };
  }
}

class ReportsStatsModel {
  final int total;
  final int approved;
  final int flagged;
  final int processing;

  ReportsStatsModel({
    required this.total,
    required this.approved,
    required this.flagged,
    required this.processing,
  });

  factory ReportsStatsModel.fromJson(Map<String, dynamic> json) {
    return ReportsStatsModel(
      total: json['total'] ?? 0,
      approved: json['approved'] ?? 0,
      flagged: json['flagged'] ?? 0,
      processing: json['processing'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'total': total,
      'approved': approved,
      'flagged': flagged,
      'processing': processing,
    };
  }

  int get pendingReview => flagged + processing;
}

class SessionsStatsModel {
  final int total;
  final int present;
  final int absent;
  final int excused;
  final int totalTimeMinutes;

  SessionsStatsModel({
    required this.total,
    required this.present,
    required this.absent,
    required this.excused,
    required this.totalTimeMinutes,
  });

  factory SessionsStatsModel.fromJson(Map<String, dynamic> json) {
    return SessionsStatsModel(
      total: json['total'] ?? 0,
      present: json['present'] ?? 0,
      absent: json['absent'] ?? 0,
      excused: json['excused'] ?? 0,
      totalTimeMinutes: json['total_time_minutes'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'total': total,
      'present': present,
      'absent': absent,
      'excused': excused,
      'total_time_minutes': totalTimeMinutes,
    };
  }

  double get attendanceRate => total > 0 ? present / total : 0.0;
  double get totalHours => totalTimeMinutes / 60.0;
}

class RisksStatsModel {
  final int total;
  final int pending;
  final int resolved;
  final Map<String, int> byType;
  final Map<String, int> bySeverity;

  RisksStatsModel({
    required this.total,
    required this.pending,
    required this.resolved,
    required this.byType,
    required this.bySeverity,
  });

  factory RisksStatsModel.fromJson(Map<String, dynamic> json) {
    return RisksStatsModel(
      total: json['total'] ?? 0,
      pending: json['pending'] ?? 0,
      resolved: json['resolved'] ?? 0,
      byType: Map<String, int>.from(json['by_type'] ?? {}),
      bySeverity: Map<String, int>.from(json['by_severity'] ?? {}),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'total': total,
      'pending': pending,
      'resolved': resolved,
      'by_type': byType,
      'by_severity': bySeverity,
    };
  }
}

// ===================================================================
// MENTOR STATS
// ===================================================================

class MentorStatsModel {
  final String mentorId;
  final String name;
  final String email;
  final String? phone;
  final bool isCertified;
  final int totalReports;
  final int reportsThisWeek;
  final int totalMentees;
  final int activeMentees;
  final DateTime? lastReportDate;
  final DateTime? lastActive;
  final double totalHours;
  final int xpBalance;
  final List<RiskFlagModel> riskFlags;

  MentorStatsModel({
    required this.mentorId,
    required this.name,
    required this.email,
    this.phone,
    required this.isCertified,
    required this.totalReports,
    required this.reportsThisWeek,
    required this.totalMentees,
    required this.activeMentees,
    this.lastReportDate,
    this.lastActive,
    required this.totalHours,
    required this.xpBalance,
    this.riskFlags = const [],
  });

  factory MentorStatsModel.fromJson(Map<String, dynamic> json) {
    return MentorStatsModel(
      mentorId: json['mentor_id'],
      name: json['name'],
      email: json['email'],
      phone: json['phone'],
      isCertified: json['is_certified_active'] ?? false,
      totalReports: json['total_reports_submitted'] ?? 0,
      reportsThisWeek: json['reports_this_week'] ?? 0,
      totalMentees: json['total_mentees_served'] ?? 0,
      activeMentees: json['active_mentees'] ?? 0,
      lastReportDate: json['last_report_date'] != null
          ? DateTime.parse(json['last_report_date'])
          : null,
      lastActive: json['last_active'] != null
          ? DateTime.parse(json['last_active'])
          : null,
      totalHours: (json['total_hours'] ?? 0).toDouble(),
      xpBalance: json['xp_balance'] ?? 0,
      riskFlags: (json['risk_flags'] as List<dynamic>?)
              ?.map((r) => RiskFlagModel.fromJson(r))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'mentor_id': mentorId,
      'name': name,
      'email': email,
      'phone': phone,
      'is_certified_active': isCertified,
      'total_reports_submitted': totalReports,
      'reports_this_week': reportsThisWeek,
      'total_mentees_served': totalMentees,
      'active_mentees': activeMentees,
      'last_report_date': lastReportDate?.toIso8601String(),
      'last_active': lastActive?.toIso8601String(),
      'total_hours': totalHours,
      'xp_balance': xpBalance,
      'risk_flags': riskFlags.map((r) => r.toJson()).toList(),
    };
  }

  bool get hasRisks => riskFlags.isNotEmpty;
  bool get isInactive =>
      lastActive != null &&
      DateTime.now().difference(lastActive!).inDays >= 14;
  bool get isMissingReports =>
      riskFlags.any((r) => r.type == 'MISSING_REPORTS');
}

// ===================================================================
// MENTEE STATS
// ===================================================================

class MenteeStatsModel {
  final String menteeId;
  final String name;
  final String? phone;
  final int? age;
  final String schoolStatus;
  final String primaryMentor;
  final List<String> otherMentors;
  final DateTime? lastAttendanceDate;
  final int sessionsInPastMonth;
  final String riskStatus;
  final int daysSinceLastAttendance;

  MenteeStatsModel({
    required this.menteeId,
    required this.name,
    this.phone,
    this.age,
    required this.schoolStatus,
    required this.primaryMentor,
    this.otherMentors = const [],
    this.lastAttendanceDate,
    required this.sessionsInPastMonth,
    required this.riskStatus,
    required this.daysSinceLastAttendance,
  });

  factory MenteeStatsModel.fromJson(Map<String, dynamic> json) {
    return MenteeStatsModel(
      menteeId: json['mentee_id'],
      name: json['name'],
      phone: json['phone'],
      age: json['age'],
      schoolStatus: json['school_status'],
      primaryMentor: json['primary_mentor'],
      otherMentors: List<String>.from(json['other_mentors'] ?? []),
      lastAttendanceDate: json['last_attendance_date'] != null
          ? DateTime.parse(json['last_attendance_date'])
          : null,
      sessionsInPastMonth: json['sessions_in_past_month'] ?? 0,
      riskStatus: json['risk_status'] ?? 'CLEAR',
      daysSinceLastAttendance: json['days_since_last_attendance'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'mentee_id': menteeId,
      'name': name,
      'phone': phone,
      'age': age,
      'school_status': schoolStatus,
      'primary_mentor': primaryMentor,
      'other_mentors': otherMentors,
      'last_attendance_date': lastAttendanceDate?.toIso8601String(),
      'sessions_in_past_month': sessionsInPastMonth,
      'risk_status': riskStatus,
      'days_since_last_attendance': daysSinceLastAttendance,
    };
  }

  bool get isDuplicate => otherMentors.isNotEmpty;
  bool get isAtRisk => riskStatus == 'FLAGGED';
  bool get isOverdue => daysSinceLastAttendance >= 28;
}

// ===================================================================
// RISK FLAGS
// ===================================================================

class RiskFlagModel {
  final String id;
  final String type; // MISSING_REPORTS, MENTOR_ABSENT, MENTEE_ABSENT, PROBLEM_NOTES
  final String severity; // LOW, MEDIUM, HIGH, CRITICAL
  final String status; // PENDING, FLAGGED, RESOLVED
  final String? menteeId;
  final String? mentorId;
  final String? reportId;
  final String? notes;
  final DateTime createdAt;
  final DateTime? resolvedAt;
  final String? resolution;

  RiskFlagModel({
    required this.id,
    required this.type,
    required this.severity,
    required this.status,
    this.menteeId,
    this.mentorId,
    this.reportId,
    this.notes,
    required this.createdAt,
    this.resolvedAt,
    this.resolution,
  });

  factory RiskFlagModel.fromJson(Map<String, dynamic> json) {
    return RiskFlagModel(
      id: json['id'],
      type: json['type'],
      severity: json['severity'],
      status: json['status'],
      menteeId: json['mentee_id'],
      mentorId: json['mentor_id'],
      reportId: json['report_id'],
      notes: json['notes'],
      createdAt: DateTime.parse(json['created_at']),
      resolvedAt: json['resolved_at'] != null
          ? DateTime.parse(json['resolved_at'])
          : null,
      resolution: json['resolution'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type,
      'severity': severity,
      'status': status,
      'mentee_id': menteeId,
      'mentor_id': mentorId,
      'report_id': reportId,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
      'resolved_at': resolvedAt?.toIso8601String(),
      'resolution': resolution,
    };
  }

  String get typeLabel {
    switch (type) {
      case 'MISSING_REPORTS':
        return 'Missing Reports';
      case 'MENTOR_ABSENT':
        return 'Mentor Absent';
      case 'MENTEE_ABSENT':
        return 'Mentee Absent';
      case 'PROBLEM_NOTES':
        return 'Problem Notes';
      default:
        return type;
    }
  }

  String get severityLabel =>
      severity[0].toUpperCase() + severity.substring(1).toLowerCase();

  bool get isPending => status == 'PENDING' || status == 'FLAGGED';
}

// ===================================================================
// PERFORMANCE TRENDS
// ===================================================================

class PerformanceTrendModel {
  final List<TrendPointModel> reportsTrend;
  final List<TrendPointModel> sessionsTrend;
  final List<TrendPointModel> menteesTrend;
  final List<TrendPointModel> risksTrend;

  PerformanceTrendModel({
    required this.reportsTrend,
    required this.sessionsTrend,
    required this.menteesTrend,
    required this.risksTrend,
  });

  factory PerformanceTrendModel.fromJson(Map<String, dynamic> json) {
    return PerformanceTrendModel(
      reportsTrend: (json['reports_trend'] as List<dynamic>?)
              ?.map((t) => TrendPointModel.fromJson(t))
              .toList() ??
          [],
      sessionsTrend: (json['sessions_trend'] as List<dynamic>?)
              ?.map((t) => TrendPointModel.fromJson(t))
              .toList() ??
          [],
      menteesTrend: (json['mentees_trend'] as List<dynamic>?)
              ?.map((t) => TrendPointModel.fromJson(t))
              .toList() ??
          [],
      risksTrend: (json['risks_trend'] as List<dynamic>?)
              ?.map((t) => TrendPointModel.fromJson(t))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'reports_trend': reportsTrend.map((t) => t.toJson()).toList(),
      'sessions_trend': sessionsTrend.map((t) => t.toJson()).toList(),
      'mentees_trend': menteesTrend.map((t) => t.toJson()).toList(),
      'risks_trend': risksTrend.map((t) => t.toJson()).toList(),
    };
  }
}

class TrendPointModel {
  final DateTime date;
  final double value;

  TrendPointModel({
    required this.date,
    required this.value,
  });

  factory TrendPointModel.fromJson(Map<String, dynamic> json) {
    return TrendPointModel(
      date: DateTime.parse(json['date']),
      value: (json['value'] ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'date': date.toIso8601String(),
      'value': value,
    };
  }
}

// ===================================================================
// SESSION ANALYTICS
// ===================================================================

class SessionAnalyticsModel {
  final int totalSessions;
  final List<WeeklySessionModel> byWeek;
  final List<MentorSessionModel> byMentor;
  final List<LocationSessionModel> byLocation;
  final SessionTypeBreakdownModel byType;
  final double attendanceRate;

  SessionAnalyticsModel({
    required this.totalSessions,
    required this.byWeek,
    required this.byMentor,
    required this.byLocation,
    required this.byType,
    required this.attendanceRate,
  });

  factory SessionAnalyticsModel.fromJson(Map<String, dynamic> json) {
    return SessionAnalyticsModel(
      totalSessions: json['total_sessions'] ?? 0,
      byWeek: (json['by_week'] as List<dynamic>?)
              ?.map((w) => WeeklySessionModel.fromJson(w))
              .toList() ??
          [],
      byMentor: (json['by_mentor'] as List<dynamic>?)
              ?.map((m) => MentorSessionModel.fromJson(m))
              .toList() ??
          [],
      byLocation: (json['by_location'] as List<dynamic>?)
              ?.map((l) => LocationSessionModel.fromJson(l))
              .toList() ??
          [],
      byType: SessionTypeBreakdownModel.fromJson(json['by_type'] ?? {}),
      attendanceRate: (json['attendance_rate'] ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'total_sessions': totalSessions,
      'by_week': byWeek.map((w) => w.toJson()).toList(),
      'by_mentor': byMentor.map((m) => m.toJson()).toList(),
      'by_location': byLocation.map((l) => l.toJson()).toList(),
      'by_type': byType.toJson(),
      'attendance_rate': attendanceRate,
    };
  }
}

class WeeklySessionModel {
  final DateTime weekStart;
  final int count;
  final double totalHours;

  WeeklySessionModel({
    required this.weekStart,
    required this.count,
    required this.totalHours,
  });

  factory WeeklySessionModel.fromJson(Map<String, dynamic> json) {
    return WeeklySessionModel(
      weekStart: DateTime.parse(json['week_start']),
      count: json['count'] ?? 0,
      totalHours: (json['total_hours'] ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'week_start': weekStart.toIso8601String(),
      'count': count,
      'total_hours': totalHours,
    };
  }
}

class MentorSessionModel {
  final String mentorId;
  final String mentorName;
  final int sessions;
  final double hours;

  MentorSessionModel({
    required this.mentorId,
    required this.mentorName,
    required this.sessions,
    required this.hours,
  });

  factory MentorSessionModel.fromJson(Map<String, dynamic> json) {
    return MentorSessionModel(
      mentorId: json['mentor_id'],
      mentorName: json['mentor_name'],
      sessions: json['sessions'] ?? 0,
      hours: (json['hours'] ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'mentor_id': mentorId,
      'mentor_name': mentorName,
      'sessions': sessions,
      'hours': hours,
    };
  }
}

class LocationSessionModel {
  final String location;
  final int sessions;
  final double? latitude;
  final double? longitude;

  LocationSessionModel({
    required this.location,
    required this.sessions,
    this.latitude,
    this.longitude,
  });

  factory LocationSessionModel.fromJson(Map<String, dynamic> json) {
    return LocationSessionModel(
      location: json['location'],
      sessions: json['sessions'] ?? 0,
      latitude: json['latitude'],
      longitude: json['longitude'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'location': location,
      'sessions': sessions,
      'latitude': latitude,
      'longitude': longitude,
    };
  }
}

class SessionTypeBreakdownModel {
  final int inPerson;
  final int remote;

  SessionTypeBreakdownModel({
    required this.inPerson,
    required this.remote,
  });

  factory SessionTypeBreakdownModel.fromJson(Map<String, dynamic> json) {
    return SessionTypeBreakdownModel(
      inPerson: json['in_person'] ?? 0,
      remote: json['remote'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'in_person': inPerson,
      'remote': remote,
    };
  }

  int get total => inPerson + remote;
}
