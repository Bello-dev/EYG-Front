/// Mentor certification status from GET /mentors/status/
class MentorStatusModel {
  const MentorStatusModel({
    this.isCertified = false,
    this.certificationLevel = 0,
    this.certifiedAt,
    this.certificationCourseId,
    this.certificationCourseTitle,
    this.canSubmitReports = false,
  });

  factory MentorStatusModel.fromJson(Map<String, dynamic> json) =>
      MentorStatusModel(
        isCertified:
            json['isCertified'] as bool? ??
            json['is_certified'] as bool? ??
            false,
        certificationLevel:
            (json['certificationLevel'] as num?)?.toInt() ??
            (json['certification_level'] as num?)?.toInt() ??
            0,
        certifiedAt: _parseDate(json['certifiedAt'] ?? json['certified_at']),
        certificationCourseId:
            json['certificationCourseId'] as String? ??
            json['certification_course_id'] as String?,
        certificationCourseTitle:
            json['certificationCourseTitle'] as String? ??
            json['certification_course_title'] as String?,
        canSubmitReports:
            json['canSubmitReports'] as bool? ??
            json['can_submit_reports'] as bool? ??
            false,
      );

  static DateTime? _parseDate(Object? value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }

  final bool isCertified;
  final int certificationLevel;
  final DateTime? certifiedAt;
  final String? certificationCourseId;
  final String? certificationCourseTitle;
  final bool canSubmitReports;
}

/// Onboarding mentor candidate from GET /mentors/onboarding/mentor-candidates/
class MentorCandidateModel {
  const MentorCandidateModel({
    required this.mentorProfileId,
    required this.displayName,
    this.photoUrl,
    this.villageName,
    this.menteeCount = 0,
  });

  factory MentorCandidateModel.fromJson(Map<String, dynamic> json) =>
      MentorCandidateModel(
        mentorProfileId:
            json['mentorProfileId'] as String? ??
            json['mentor_profile_id'] as String? ??
            '',
        displayName:
            json['displayName'] as String? ??
            json['display_name'] as String? ??
            '',
        photoUrl: json['photoUrl'] as String? ?? json['photo_url'] as String?,
        villageName:
            json['villageName'] as String? ?? json['village_name'] as String?,
        menteeCount:
            (json['menteeCount'] as num?)?.toInt() ??
            (json['mentee_count'] as num?)?.toInt() ??
            0,
      );

  final String mentorProfileId;
  final String displayName;
  final String? photoUrl;
  final String? villageName;
  final int menteeCount;
}
