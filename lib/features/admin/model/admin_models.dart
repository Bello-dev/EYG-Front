/// Dashboard data models for admin/staff views
library;

import 'package:easy_localization/easy_localization.dart';

import '../../auth/model/user_model.dart';

String _asString(dynamic value, {String fallback = ''}) {
  if (value == null) return fallback;
  final str = value.toString().trim();
  return str.isEmpty ? fallback : str;
}

int _asInt(dynamic value, {int fallback = 0}) {
  if (value == null) return fallback;
  if (value is int) return value;
  if (value is double) return value.toInt();
  return int.tryParse(value.toString()) ?? fallback;
}

double _asDouble(dynamic value, {double fallback = 0.0}) {
  if (value == null) return fallback;
  if (value is double) return value;
  if (value is int) return value.toDouble();
  return double.tryParse(value.toString()) ?? fallback;
}

bool _asBool(dynamic value, {bool fallback = false}) {
  if (value == null) return fallback;
  if (value is bool) return value;
  final normalized = value.toString().toLowerCase();
  if (normalized == 'true' || normalized == '1') return true;
  if (normalized == 'false' || normalized == '0') return false;
  return fallback;
}

DateTime? _asDateTime(dynamic value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString());
}

class AdminDailyQuoteModel {
  AdminDailyQuoteModel({
    required this.id,
    required this.textContent,
    required this.textContentEn,
    required this.textContentFr,
    required this.author,
    required this.displayDate,
    required this.startsAt,
    required this.expiresAt,
    required this.isActive,
  });

  factory AdminDailyQuoteModel.fromJson(
    Map<String, dynamic> json,
  ) => AdminDailyQuoteModel(
    id: _asString(json['id']),
    textContent: _asString(_get(json, ['text_content', 'textContent'])),
    textContentEn: _asString(_get(json, ['text_content_en', 'textContentEn'])),
    textContentFr: _asString(_get(json, ['text_content_fr', 'textContentFr'])),
    author: _asString(json['author']),
    displayDate:
        _asDateTime(_get(json, ['display_date', 'displayDate'])) ??
        DateTime.now(),
    startsAt:
        _asDateTime(_get(json, ['starts_at', 'startsAt'])) ?? DateTime.now(),
    expiresAt:
        _asDateTime(_get(json, ['expires_at', 'expiresAt'])) ??
        DateTime.now().add(const Duration(hours: 24)),
    isActive: _asBool(_get(json, ['is_active', 'isActive']), fallback: true),
  );

  final String id;
  final String textContent;
  final String textContentEn;
  final String textContentFr;
  final String author;
  final DateTime displayDate;
  final DateTime startsAt;
  final DateTime expiresAt;
  final bool isActive;

  bool get isExpired => expiresAt.isBefore(DateTime.now());
}

// Helper to pick the first existing key from a list of possible keys.
dynamic _get(Map<String, dynamic> json, List<String> keys) {
  for (final k in keys) {
    if (json.containsKey(k)) return json[k];
  }
  return null;
}

class AdminUserModel {
  AdminUserModel({
    required this.id,
    required this.phoneNumber,
    required this.email,
    required this.role,
    required this.displayName,
    required this.firstName,
    required this.lastName,
    required this.bio,
    required this.photoUrl,
    this.countryCode = '',
    this.city = '',
    this.supervisedMentorIds = const [],
    required this.isPhoneVerified,
    required this.isEmailVerified,
    required this.germsBalance,
    required this.profileComplete,
    required this.isBanned,
    required this.isActive,
    required this.isStaff,
    required this.isSuperuser,
    required this.isOfflineManaged,
    required this.createdAt,
    required this.updatedAt,
  });

  factory AdminUserModel.fromJson(Map<String, dynamic> json) => AdminUserModel(
    id: _asString(json['id']),
    phoneNumber: _asString(_get(json, ['phone_number', 'phoneNumber'])),
    email: _asString(json['email']),
    role: UserRole.fromString(_asString(json['role'], fallback: 'MENTEE')),
    displayName: _asString(_get(json, ['display_name', 'displayName'])),
    firstName: _asString(_get(json, ['first_name', 'firstName'])),
    lastName: _asString(_get(json, ['last_name', 'lastName'])),
    bio: _asString(json['bio']),
    photoUrl: _asString(_get(json, ['photo_url', 'photoUrl'])),
    countryCode: _asString(_get(json, ['country_code', 'countryCode'])),
    city: _asString(json['city']),
    supervisedMentorIds:
        (_get(json, ['supervised_mentor_ids', 'supervisedMentorIds'])
                as List<dynamic>?)
            ?.map(_asString)
            .where((id) => id.isNotEmpty)
            .toList() ??
        const [],
    isPhoneVerified: _asBool(
      _get(json, ['is_phone_verified', 'isPhoneVerified']),
    ),
    isEmailVerified: _asBool(
      _get(json, ['is_email_verified', 'isEmailVerified']),
    ),
    germsBalance: _asInt(_get(json, ['germs_balance', 'germsBalance'])),
    profileComplete: _asBool(
      _get(json, ['profile_complete', 'profileComplete']),
    ),
    isBanned: _asBool(_get(json, ['is_banned', 'isBanned'])),
    isActive: _asBool(_get(json, ['is_active', 'isActive']), fallback: true),
    isStaff: _asBool(_get(json, ['is_staff', 'isStaff'])),
    isSuperuser: _asBool(_get(json, ['is_superuser', 'isSuperuser'])),
    isOfflineManaged: _asBool(
      _get(json, ['is_offline_managed', 'isOfflineManaged']),
    ),
    createdAt: _asDateTime(_get(json, ['created_at', 'createdAt'])),
    updatedAt: _asDateTime(_get(json, ['updated_at', 'updatedAt'])),
  );

  final String id;
  final String phoneNumber;
  final String email;
  final UserRole role;
  final String displayName;
  final String firstName;
  final String lastName;
  final String bio;
  final String photoUrl;
  final String countryCode;
  final String city;
  final List<String> supervisedMentorIds;
  final bool isPhoneVerified;
  final bool isEmailVerified;
  final int germsBalance;
  final bool profileComplete;
  final bool isBanned;
  final bool isActive;
  final bool isStaff;
  final bool isSuperuser;
  final bool isOfflineManaged;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  String get title {
    final name = displayName.trim();
    if (name.isNotEmpty) return name;
    final fullName = '$firstName $lastName'.trim();
    if (fullName.isNotEmpty) return fullName;
    if (email.isNotEmpty) return email;
    return phoneNumber;
  }

  bool get isSuspended => isBanned || !isActive;

  String get statusKey {
    if (isBanned) return 'admin.users_status_suspended';
    if (!isActive) return 'admin.users_status_inactive';
    if (!profileComplete) return 'admin.users_status_incomplete';
    return 'admin.users_status_active';
  }
}

class AdminCourseValidationIssueModel {
  const AdminCourseValidationIssueModel({
    required this.code,
    required this.message,
    required this.sectionId,
    required this.moduleId,
  });

  factory AdminCourseValidationIssueModel.fromJson(Map<String, dynamic> json) =>
      AdminCourseValidationIssueModel(
        code: _asString(json['code']),
        message: _asString(json['message']),
        sectionId: _asString(_get(json, ['section_id', 'sectionId'])),
        moduleId: _asString(_get(json, ['module_id', 'moduleId'])),
      );

  final String code;
  final String message;
  final String sectionId;
  final String moduleId;
}

class AdminCourseValidationModel {
  const AdminCourseValidationModel({
    required this.isComplete,
    required this.canPublish,
    required this.issues,
  });

  factory AdminCourseValidationModel.fromJson(Map<String, dynamic>? json) {
    final data = json ?? const <String, dynamic>{};
    final issueList = data['issues'] as List<dynamic>? ?? const [];
    return AdminCourseValidationModel(
      isComplete: _asBool(_get(data, ['is_complete', 'isComplete'])),
      canPublish: _asBool(_get(data, ['can_publish', 'canPublish'])),
      issues: issueList
          .map(
            (entry) => AdminCourseValidationIssueModel.fromJson(
              entry as Map<String, dynamic>,
            ),
          )
          .toList(),
    );
  }

  final bool isComplete;
  final bool canPublish;
  final List<AdminCourseValidationIssueModel> issues;

  static const empty = AdminCourseValidationModel(
    isComplete: false,
    canPublish: false,
    issues: [],
  );
}

class AdminQuizQuestionModel {
  const AdminQuizQuestionModel({
    required this.id,
    required this.questionText,
    required this.optionA,
    required this.optionB,
    required this.optionC,
    required this.optionD,
    required this.correctOption,
    required this.orderIndex,
    required this.durationSeconds,
  });

  factory AdminQuizQuestionModel.fromJson(Map<String, dynamic> json) =>
      AdminQuizQuestionModel(
        id: _asString(json['id']),
        questionText: _asString(_get(json, ['question_text', 'questionText'])),
        optionA: _asString(_get(json, ['option_a', 'optionA'])),
        optionB: _asString(_get(json, ['option_b', 'optionB'])),
        optionC: _asString(_get(json, ['option_c', 'optionC'])),
        optionD: _asString(_get(json, ['option_d', 'optionD'])),
        correctOption: _asString(
          _get(json, ['correct_option', 'correctOption']),
          fallback: 'A',
        ),
        orderIndex: _asInt(_get(json, ['order_index', 'orderIndex'])),
        durationSeconds: _asInt(
          _get(json, ['duration_seconds', 'durationSeconds']),
          fallback: 40,
        ),
      );

  final String id;
  final String questionText;
  final String optionA;
  final String optionB;
  final String optionC;
  final String optionD;
  final String correctOption;
  final int orderIndex;
  final int durationSeconds;
}

class AdminQuizModel {
  const AdminQuizModel({
    required this.id,
    required this.quizType,
    required this.minPassScore,
    required this.questionCount,
    required this.questions,
  });

  factory AdminQuizModel.fromJson(Map<String, dynamic>? json) {
    final data = json ?? const <String, dynamic>{};
    final questionList = data['questions'] as List<dynamic>? ?? const [];
    return AdminQuizModel(
      id: _asString(data['id']),
      quizType: _asString(_get(data, ['quiz_type', 'quizType'])),
      minPassScore: _asInt(_get(data, ['min_pass_score', 'minPassScore'])),
      questionCount: _asInt(_get(data, ['question_count', 'questionCount'])),
      questions: questionList
          .map(
            (entry) =>
                AdminQuizQuestionModel.fromJson(entry as Map<String, dynamic>),
          )
          .toList(),
    );
  }

  final String id;
  final String quizType;
  final int minPassScore;
  final int questionCount;
  final List<AdminQuizQuestionModel> questions;

  bool get exists => id.isNotEmpty;
}

class AdminModuleModel {
  const AdminModuleModel({
    required this.id,
    required this.title,
    required this.type,
    required this.assetProvider,
    required this.assetStatus,
    required this.originalFilename,
    required this.mimeType,
    required this.textContent,
    required this.fileSize,
    required this.externalAssetId,
    required this.orderIndex,
    required this.durationMinutes,
    this.accessUrl,
    this.accessType,
    this.streamVideoId,
    this.streamLibraryId,
    this.expiresAt,
  });

  factory AdminModuleModel.fromJson(
    Map<String, dynamic> json,
  ) => AdminModuleModel(
    id: _asString(json['id']),
    title: _asString(json['title']),
    type: _asString(json['type']),
    assetProvider: _asString(_get(json, ['asset_provider', 'assetProvider'])),
    assetStatus: _asString(_get(json, ['asset_status', 'assetStatus'])),
    originalFilename: _asString(
      _get(json, ['original_filename', 'originalFilename']),
    ),
    mimeType: _asString(_get(json, ['mime_type', 'mimeType'])),
    textContent: _asString(_get(json, ['text_content', 'textContent'])),
    fileSize: _asInt(_get(json, ['file_size', 'fileSize'])),
    externalAssetId: _asString(
      _get(json, ['external_asset_id', 'externalAssetId']),
    ),
    orderIndex: _asInt(_get(json, ['order_index', 'orderIndex'])),
    durationMinutes: _asInt(
      _get(json, ['duration_minutes', 'durationMinutes']),
    ),
    accessUrl: _asString(_get(json, ['access_url', 'accessUrl'])),
    accessType: _asString(_get(json, ['access_type', 'accessType'])),
    streamVideoId: _asString(_get(json, ['stream_video_id', 'streamVideoId'])),
    streamLibraryId: _asString(
      _get(json, ['stream_library_id', 'streamLibraryId']),
    ),
    expiresAt: _asDateTime(_get(json, ['expires_at', 'expiresAt'])),
  );

  final String id;
  final String title;
  final String type;
  final String assetProvider;
  final String assetStatus;
  final String originalFilename;
  final String mimeType;
  final String textContent;
  final int fileSize;
  final String externalAssetId;
  final int orderIndex;
  final int durationMinutes;
  final String? accessUrl;
  final String? accessType;
  final String? streamVideoId;
  final String? streamLibraryId;
  final DateTime? expiresAt;

  bool get needsAsset => type != 'TEXT_ARTICLE';
  bool get assetReady => !needsAsset || assetStatus == 'READY';
}

class AdminSectionModel {
  const AdminSectionModel({
    required this.id,
    required this.title,
    required this.description,
    required this.orderIndex,
    required this.moduleCount,
    required this.modules,
    required this.quiz,
  });

  factory AdminSectionModel.fromJson(Map<String, dynamic> json) {
    final modules = json['modules'] as List<dynamic>? ?? const [];
    final quizData = _get(json, ['quiz']);
    return AdminSectionModel(
      id: _asString(json['id']),
      title: _asString(json['title']),
      description: _asString(json['description']),
      orderIndex: _asInt(_get(json, ['order_index', 'orderIndex'])),
      moduleCount: _asInt(_get(json, ['module_count', 'moduleCount'])),
      modules: modules
          .map(
            (entry) => AdminModuleModel.fromJson(entry as Map<String, dynamic>),
          )
          .toList(),
      quiz: quizData is Map<String, dynamic>
          ? AdminQuizModel.fromJson(quizData)
          : AdminQuizModel.fromJson(null),
    );
  }

  final String id;
  final String title;
  final String description;
  final int orderIndex;
  final int moduleCount;
  final List<AdminModuleModel> modules;
  final AdminQuizModel quiz;
}

class AdminCourseModel {
  const AdminCourseModel({
    required this.id,
    required this.title,
    required this.description,
    required this.minGlobalProgress,
    required this.minPassScore,
    required this.rewardGerms,
    required this.isCertificationCourse,
    required this.requiredForMentorCertification,
    required this.isPublished,
    required this.sectionCount,
    required this.moduleCount,
    required this.sections,
    required this.finalQuiz,
    required this.validation,
  });

  factory AdminCourseModel.fromJson(Map<String, dynamic> json) {
    final sections = json['sections'] as List<dynamic>? ?? const [];
    final finalQuizData = _get(json, ['final_quiz', 'finalQuiz']);
    final validationData = _get(json, ['validation']);
    return AdminCourseModel(
      id: _asString(json['id']),
      title: _asString(json['title']),
      description: _asString(json['description']),
      minGlobalProgress: _asInt(
        _get(json, ['min_global_progress', 'minGlobalProgress']),
      ),
      minPassScore: _asInt(_get(json, ['min_pass_score', 'minPassScore'])),
      rewardGerms: _asInt(_get(json, ['reward_germs', 'rewardGerms'])),
      isCertificationCourse: _asBool(
        _get(json, ['is_certification_course', 'isCertificationCourse']),
      ),
      requiredForMentorCertification: _asBool(
        _get(json, [
          'required_for_mentor_certification',
          'requiredForMentorCertification',
        ]),
      ),
      isPublished: _asBool(_get(json, ['is_published', 'isPublished'])),
      sectionCount: _asInt(_get(json, ['section_count', 'sectionCount'])),
      moduleCount: _asInt(_get(json, ['module_count', 'moduleCount'])),
      sections: sections
          .map(
            (entry) =>
                AdminSectionModel.fromJson(entry as Map<String, dynamic>),
          )
          .toList(),
      finalQuiz: finalQuizData is Map<String, dynamic>
          ? AdminQuizModel.fromJson(finalQuizData)
          : AdminQuizModel.fromJson(null),
      validation: validationData is Map<String, dynamic>
          ? AdminCourseValidationModel.fromJson(validationData)
          : AdminCourseValidationModel.empty,
    );
  }

  final String id;
  final String title;
  final String description;
  final int minGlobalProgress;
  final int minPassScore;
  final int rewardGerms;
  final bool isCertificationCourse;
  final bool requiredForMentorCertification;
  final bool isPublished;
  final int sectionCount;
  final int moduleCount;
  final List<AdminSectionModel> sections;
  final AdminQuizModel finalQuiz;
  final AdminCourseValidationModel validation;
}

// ===================================================================
// WEEK OVERVIEW
// ===================================================================

class WeekOverviewModel {
  WeekOverviewModel({
    required this.weekStartDate,
    required this.weekEndDate,
    required this.reports,
    required this.sessions,
    required this.risks,
  });

  factory WeekOverviewModel.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    return WeekOverviewModel(
      weekStartDate:
          _asDateTime(_get(json, ['week_start_date', 'weekStartDate'])) ?? now,
      weekEndDate:
          _asDateTime(
            _get(json, ['week_end', 'weekEnd', 'week_end_date', 'weekEndDate']),
          ) ??
          now,
      reports: ReportsStatsModel.fromJson(
        (_get(json, ['reports', 'reports']) as Map<String, dynamic>?) ?? {},
      ),
      sessions: SessionsStatsModel.fromJson(
        (_get(json, ['sessions', 'sessions']) as Map<String, dynamic>?) ?? {},
      ),
      risks: RisksStatsModel.fromJson(
        (_get(json, ['risks', 'risks']) as Map<String, dynamic>?) ?? {},
      ),
    );
  }
  final DateTime weekStartDate;
  final DateTime weekEndDate;
  final ReportsStatsModel reports;
  final SessionsStatsModel sessions;
  final RisksStatsModel risks;

  Map<String, dynamic> toJson() => {
    'week_start_date': weekStartDate.toIso8601String(),
    'week_end': weekEndDate.toIso8601String(),
    'reports': reports.toJson(),
    'sessions': sessions.toJson(),
    'risks': risks.toJson(),
  };
}

class ReportsStatsModel {
  ReportsStatsModel({
    required this.total,
    required this.approved,
    required this.flagged,
    required this.processing,
  });

  factory ReportsStatsModel.fromJson(Map<String, dynamic> json) =>
      ReportsStatsModel(
        total: _asInt(json['total']),
        approved: _asInt(json['approved']),
        flagged: _asInt(json['flagged']),
        processing: _asInt(json['processing']),
      );
  final int total;
  final int approved;
  final int flagged;
  final int processing;

  Map<String, dynamic> toJson() => {
    'total': total,
    'approved': approved,
    'flagged': flagged,
    'processing': processing,
  };

  int get pendingReview => flagged + processing;
}

class SessionsStatsModel {
  SessionsStatsModel({
    required this.total,
    required this.present,
    required this.absent,
    required this.excused,
    required this.totalTimeMinutes,
  });

  factory SessionsStatsModel.fromJson(Map<String, dynamic> json) =>
      SessionsStatsModel(
        total: _asInt(json['total']),
        present: _asInt(json['present']),
        absent: _asInt(json['absent']),
        excused: _asInt(json['excused']),
        totalTimeMinutes: _asInt(
          _get(json, ['total_time_minutes', 'totalTimeMinutes']),
        ),
      );
  final int total;
  final int present;
  final int absent;
  final int excused;
  final int totalTimeMinutes;

  Map<String, dynamic> toJson() => {
    'total': total,
    'present': present,
    'absent': absent,
    'excused': excused,
    'total_time_minutes': totalTimeMinutes,
  };

  double get attendanceRate => total > 0 ? present / total : 0.0;
  double get totalHours => totalTimeMinutes / 60.0;
}

class RisksStatsModel {
  RisksStatsModel({
    required this.total,
    required this.pending,
    required this.resolved,
    required this.byType,
    required this.bySeverity,
  });

  factory RisksStatsModel.fromJson(Map<String, dynamic> json) =>
      RisksStatsModel(
        total: _asInt(json['total']),
        pending: _asInt(json['pending']),
        resolved: _asInt(json['resolved']),
        byType: Map<String, int>.from(_get(json, ['by_type', 'byType']) ?? {}),
        bySeverity: Map<String, int>.from(
          _get(json, ['by_severity', 'bySeverity']) ?? {},
        ),
      );
  final int total;
  final int pending;
  final int resolved;
  final Map<String, int> byType;
  final Map<String, int> bySeverity;

  Map<String, dynamic> toJson() => {
    'total': total,
    'pending': pending,
    'resolved': resolved,
    'by_type': byType,
    'by_severity': bySeverity,
  };
}

// ===================================================================
// MENTOR STATS
// ===================================================================

class MentorStatsModel {
  MentorStatsModel({
    required this.mentorId,
    this.userId = '',
    this.role = '',
    required this.name,
    required this.email,
    this.phone,
    this.villageName = '',
    this.city = '',
    this.photoUrl = '',
    required this.isCertified,
    required this.totalReports,
    required this.reportsThisWeek,
    required this.totalMentees,
    required this.activeMentees,
    this.capacity = 5,
    this.reportComplianceRate = 0,
    this.sessions = 0,
    this.present = 0,
    this.absent = 0,
    this.menteeActivity = const [],
    this.lastReportDate,
    this.lastActive,
    required this.totalHours,
    required this.xpBalance,
    this.riskFlags = const [],
  });

  factory MentorStatsModel.fromJson(
    Map<String, dynamic> json,
  ) => MentorStatsModel(
    mentorId: _asString(_get(json, ['mentor_id', 'id']), fallback: 'unknown'),
    userId: _asString(_get(json, ['user_id', 'userId'])),
    role: _asString(json['role']),
    name: _asString(
      _get(json, [
        'name',
        'display_name',
        'displayName',
        'phone_number',
        'phoneNumber',
      ]),
      fallback: tr('admin.unknown_mentor'),
    ),
    email: _asString(_get(json, ['email', 'phone_number', 'phoneNumber'])),
    phone: _asString(_get(json, ['phone', 'phone_number', 'phoneNumber'])),
    villageName: _asString(_get(json, ['village_name', 'villageName'])),
    city: _asString(_get(json, ['city'])),
    photoUrl: _asString(_get(json, ['photo_url', 'photoUrl'])),
    isCertified: _asBool(
      _get(json, ['is_certified_active', 'isCertifiedActive']),
    ),
    totalReports: _asInt(
      _get(json, [
        'total_reports_submitted',
        'totalReportsSubmitted',
        'report_count',
        'reportCount',
      ]),
    ),
    reportsThisWeek: _asInt(
      _get(json, ['reports_this_week', 'reportsThisWeek']),
    ),
    totalMentees: _asInt(
      _get(json, [
        'total_mentees_served',
        'totalMenteesServed',
        'mentee_count',
        'menteeCount',
      ]),
    ),
    activeMentees: _asInt(
      _get(json, [
        'active_mentees',
        'activeMentees',
        'mentee_count',
        'menteeCount',
      ]),
    ),
    capacity: _asInt(json['capacity'], fallback: 5),
    reportComplianceRate: _asInt(
      _get(json, ['report_compliance_rate', 'reportComplianceRate']),
    ),
    sessions: _asInt(json['sessions']),
    present: _asInt(json['present']),
    absent: _asInt(json['absent']),
    menteeActivity:
        (_get(json, ['mentee_activity', 'menteeActivity']) as List? ?? const [])
            .map((value) => Map<String, dynamic>.from(value as Map))
            .toList(),
    lastReportDate: _asDateTime(
      _get(json, ['last_report_date', 'lastReportDate']),
    ),
    lastActive: _asDateTime(
      _get(json, [
        'last_active',
        'lastActive',
        'updated_at',
        'updatedAt',
        'created_at',
        'createdAt',
      ]),
    ),
    totalHours: _asDouble(_get(json, ['total_hours', 'totalHours'])),
    xpBalance: _asInt(_get(json, ['xp_balance', 'xpBalance'])),
    riskFlags:
        (_get(json, ['risk_flags', 'riskFlags']) as List<dynamic>?)
            ?.map((r) => RiskFlagModel.fromJson(r as Map<String, dynamic>))
            .toList() ??
        [],
  );
  final String mentorId;
  final String userId;
  final String role;
  final String name;
  final String email;
  final String? phone;
  final String villageName;
  final String city;
  final String photoUrl;
  final bool isCertified;

  String get placeLabel {
    final village = villageName.trim();
    if (village.isNotEmpty) return village;
    return city.trim();
  }

  final int totalReports;
  final int reportsThisWeek;
  final int totalMentees;
  final int activeMentees;
  final int capacity;
  final int reportComplianceRate;
  final int sessions;
  final int present;
  final int absent;
  final List<Map<String, dynamic>> menteeActivity;
  final DateTime? lastReportDate;
  final DateTime? lastActive;
  final double totalHours;
  final int xpBalance;
  final List<RiskFlagModel> riskFlags;

  Map<String, dynamic> toJson() => {
    'mentor_id': mentorId,
    'name': name,
    'email': email,
    'phone': phone,
    'is_certified_active': isCertified,
    'total_reports_submitted': totalReports,
    'reports_this_week': reportsThisWeek,
    'total_mentees_served': totalMentees,
    'active_mentees': activeMentees,
    'capacity': capacity,
    'report_compliance_rate': reportComplianceRate,
    'sessions': sessions,
    'present': present,
    'absent': absent,
    'mentee_activity': menteeActivity,
    'last_report_date': lastReportDate?.toIso8601String(),
    'last_active': lastActive?.toIso8601String(),
    'total_hours': totalHours,
    'xp_balance': xpBalance,
    'risk_flags': riskFlags.map((r) => r.toJson()).toList(),
  };

  bool get hasRisks => riskFlags.isNotEmpty;
  bool get isInactive =>
      lastActive != null && DateTime.now().difference(lastActive!).inDays >= 14;
  bool get isMissingReports =>
      riskFlags.any((r) => r.type == 'MISSING_REPORTS');
}

// ===================================================================
// MENTEE STATS
// ===================================================================

class MenteeStatsModel {
  MenteeStatsModel({
    required this.menteeId,
    required this.name,
    this.photoUrl = '',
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

  factory MenteeStatsModel.fromJson(
    Map<String, dynamic> json,
  ) => MenteeStatsModel(
    menteeId: _asString(_get(json, ['mentee_id', 'id']), fallback: 'unknown'),
    name: _asString(
      _get(json, ['name', 'full_name', 'display_name', 'displayName']),
      fallback: tr('admin.unknown_mentee'),
    ),
    photoUrl: _asString(_get(json, ['photo_url', 'photoUrl'])),
    phone: _asString(_get(json, ['phone', 'phone_number', 'phoneNumber'])),
    age: _get(json, ['age']) == null ? null : _asInt(_get(json, ['age'])),
    schoolStatus: _asString(
      _get(json, ['school_status', 'schoolStatus']),
      fallback: 'IN_SCHOOL',
    ),
    primaryMentor: _asString(
      _get(json, ['primary_mentor', 'primaryMentor']),
      fallback: tr('admin.unassigned'),
    ),
    otherMentors:
        (_get(json, ['other_mentors', 'otherMentors']) as List<dynamic>? ?? [])
            .map(_asString)
            .where((item) => item.isNotEmpty)
            .toList(),
    lastAttendanceDate: _asDateTime(
      _get(json, ['last_attendance_date', 'lastAttendanceDate']),
    ),
    sessionsInPastMonth: _asInt(
      _get(json, ['sessions_in_past_month', 'sessionsInPastMonth']),
    ),
    riskStatus: _asString(
      _get(json, ['risk_status', 'riskStatus']),
      fallback: 'CLEAR',
    ),
    daysSinceLastAttendance: _asInt(
      _get(json, ['days_since_last_attendance', 'daysSinceLastAttendance']),
    ),
  );
  final String menteeId;
  final String name;
  final String photoUrl;
  final String? phone;
  final int? age;
  final String schoolStatus;
  final String primaryMentor;
  final List<String> otherMentors;
  final DateTime? lastAttendanceDate;
  final int sessionsInPastMonth;
  final String riskStatus;
  final int daysSinceLastAttendance;

  Map<String, dynamic> toJson() => {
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

  bool get isDuplicate => otherMentors.isNotEmpty;
  bool get isAtRisk => riskStatus == 'FLAGGED';
  bool get isOverdue => daysSinceLastAttendance >= 28;
}

// ===================================================================
// RISK FLAGS
// ===================================================================

class RiskFlagModel {
  RiskFlagModel({
    required this.id,
    required this.type,
    required this.severity,
    required this.status,
    this.menteeId,
    this.mentorId,
    this.reportId,
    this.notes,
    this.menteeName,
    this.menteePhotoUrl = '',
    this.reporterName,
    this.reporterPhotoUrl = '',
    this.menteeCity,
    required this.createdAt,
    this.resolvedAt,
    this.resolution,
    this.progress = 'OPEN',
    this.progressNotes = '',
    this.events = const [],
  });

  factory RiskFlagModel.fromJson(Map<String, dynamic> json) => RiskFlagModel(
    id: _asString(_get(json, ['id']), fallback: 'unknown'),
    type: _asString(
      _get(json, ['type', 'risk_type', 'riskType']),
      fallback: 'PROBLEM_NOTES',
    ),
    severity: _asString(_get(json, ['severity']), fallback: 'MEDIUM'),
    status: (_asString(_get(json, ['status'])).toUpperCase().isNotEmpty
        ? _asString(_get(json, ['status'])).toUpperCase()
        : (_asBool(_get(json, ['is_resolved', 'isResolved']))
              ? 'RESOLVED'
              : 'PENDING')),
    menteeId: _asString(_get(json, ['mentee_id', 'mentee', 'menteeId'])),
    mentorId: _asString(_get(json, ['mentor_id', 'mentorId'])),
    reportId: _asString(_get(json, ['report_id', 'report', 'reportId'])),
    notes: _asString(
      _get(json, ['details', 'notes', 'resolution_notes', 'resolutionNotes']),
    ),
    menteeName: _asString(_get(json, ['mentee_name', 'menteeName'])),
    menteePhotoUrl: _asString(
      _get(json, ['mentee_photo_url', 'menteePhotoUrl']),
    ),
    reporterName: _asString(_get(json, ['reporter_name', 'reporterName'])),
    reporterPhotoUrl: _asString(
      _get(json, ['reporter_photo_url', 'reporterPhotoUrl']),
    ),
    menteeCity: _asString(_get(json, ['mentee_city', 'menteeCity', 'city'])),
    createdAt:
        _asDateTime(_get(json, ['created_at', 'createdAt'])) ?? DateTime.now(),
    resolvedAt: _asDateTime(_get(json, ['resolved_at', 'resolvedAt'])),
    resolution: _asString(
      _get(json, ['resolution', 'resolution_notes', 'resolutionNotes']),
    ),
    progress: _asString(
      _get(json, ['progress']),
      fallback: 'OPEN',
    ).toUpperCase(),
    progressNotes: _asString(_get(json, ['progress_notes', 'progressNotes'])),
    events: [
      for (final raw in (_get(json, ['events']) as List<dynamic>? ?? const []))
        if (raw is Map) RiskEventModel.fromJson(Map<String, dynamic>.from(raw)),
    ],
  );
  final String id;
  final String progress; // OPEN, FOLLOW_UP, INTERVENTION, RESOLVED
  final String progressNotes;
  final List<RiskEventModel> events;
  final String
  type; // MISSING_REPORTS, MENTOR_ABSENT, MENTEE_ABSENT, PROBLEM_NOTES
  final String severity; // LOW, MEDIUM, HIGH, CRITICAL
  final String status; // PENDING, FLAGGED, RESOLVED
  final String? menteeId;
  final String? mentorId;
  final String? reportId;
  final String? notes;
  final String? menteeName;
  final String menteePhotoUrl;
  final String? reporterName;
  final String reporterPhotoUrl;
  final String? menteeCity;
  final DateTime createdAt;
  final DateTime? resolvedAt;
  final String? resolution;

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'severity': severity,
    'status': status,
    'mentee_id': menteeId,
    'mentor_id': mentorId,
    'report_id': reportId,
    'notes': notes,
    'mentee_name': menteeName,
    'mentee_city': menteeCity,
    'created_at': createdAt.toIso8601String(),
    'resolved_at': resolvedAt?.toIso8601String(),
    'resolution': resolution,
  };

  String get typeLabel {
    switch (type) {
      case 'MISSING_REPORTS':
        return tr('admin.risk_missing_reports');
      case 'MENTOR_ABSENT':
        return tr('admin.risk_mentor_absent');
      case 'MENTEE_ABSENT':
        return tr('admin.risk_mentee_absent');
      case 'PROBLEM_NOTES':
        return tr('admin.risk_problem_notes');
      case 'ABSENTEEISM':
        return tr('admin.risk_absenteeism');
      case 'GPS_MISMATCH':
        return tr('admin.risk_gps_mismatch');
      case 'DROPOUT':
        return tr('admin.risk_dropout');
      default:
        return type;
    }
  }

  String get severityLabel {
    switch (severity.toUpperCase()) {
      case 'LOW':
        return tr('admin.severity_low');
      case 'MEDIUM':
        return tr('admin.severity_medium');
      case 'HIGH':
        return tr('admin.severity_high');
      case 'CRITICAL':
        return tr('admin.severity_critical');
      default:
        if (severity.isEmpty) return tr('admin.severity_unknown');
        return severity[0].toUpperCase() + severity.substring(1).toLowerCase();
    }
  }

  bool get isPending => status == 'PENDING' || status == 'FLAGGED';
}

// ===================================================================
// PERFORMANCE TRENDS
// ===================================================================

class PerformanceTrendModel {
  PerformanceTrendModel({
    required this.reportsTrend,
    required this.sessionsTrend,
    required this.menteesTrend,
    required this.risksTrend,
  });

  factory PerformanceTrendModel.fromJson(
    Map<String, dynamic> json,
  ) => PerformanceTrendModel(
    reportsTrend:
        (_get(json, ['reports_trend', 'reportsTrend']) as List<dynamic>?)
            ?.map((t) => TrendPointModel.fromJson(t as Map<String, dynamic>))
            .toList() ??
        [],
    sessionsTrend:
        (_get(json, ['sessions_trend', 'sessionsTrend']) as List<dynamic>?)
            ?.map((t) => TrendPointModel.fromJson(t as Map<String, dynamic>))
            .toList() ??
        [],
    menteesTrend:
        (_get(json, ['mentees_trend', 'menteesTrend']) as List<dynamic>?)
            ?.map((t) => TrendPointModel.fromJson(t as Map<String, dynamic>))
            .toList() ??
        [],
    risksTrend:
        (_get(json, ['risks_trend', 'risksTrend']) as List<dynamic>?)
            ?.map((t) => TrendPointModel.fromJson(t as Map<String, dynamic>))
            .toList() ??
        [],
  );
  final List<TrendPointModel> reportsTrend;
  final List<TrendPointModel> sessionsTrend;
  final List<TrendPointModel> menteesTrend;
  final List<TrendPointModel> risksTrend;

  Map<String, dynamic> toJson() => {
    'reports_trend': reportsTrend.map((t) => t.toJson()).toList(),
    'sessions_trend': sessionsTrend.map((t) => t.toJson()).toList(),
    'mentees_trend': menteesTrend.map((t) => t.toJson()).toList(),
    'risks_trend': risksTrend.map((t) => t.toJson()).toList(),
  };
}

class TrendPointModel {
  TrendPointModel({required this.date, required this.value});

  factory TrendPointModel.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    return TrendPointModel(
      date: _asDateTime(json['date']) ?? now,
      value: _asDouble(json['value']),
    );
  }
  final DateTime date;
  final double value;

  Map<String, dynamic> toJson() => {
    'date': date.toIso8601String(),
    'value': value,
  };
}

// ===================================================================
// SESSION ANALYTICS
// ===================================================================

class SessionAnalyticsModel {
  SessionAnalyticsModel({
    required this.totalSessions,
    required this.byWeek,
    required this.byMentor,
    required this.byLocation,
    required this.byType,
    required this.attendanceRate,
  });

  factory SessionAnalyticsModel.fromJson(
    Map<String, dynamic> json,
  ) => SessionAnalyticsModel(
    totalSessions: _asInt(_get(json, ['total_sessions', 'totalSessions'])),
    byWeek:
        (_get(json, ['by_week', 'byWeek']) as List<dynamic>?)
            ?.map((w) => WeeklySessionModel.fromJson(w as Map<String, dynamic>))
            .toList() ??
        [],
    byMentor:
        (_get(json, ['by_mentor', 'byMentor']) as List<dynamic>?)
            ?.map((m) => MentorSessionModel.fromJson(m as Map<String, dynamic>))
            .toList() ??
        [],
    byLocation:
        (_get(json, ['by_location', 'byLocation']) as List<dynamic>?)
            ?.map(
              (l) => LocationSessionModel.fromJson(l as Map<String, dynamic>),
            )
            .toList() ??
        [],
    byType: SessionTypeBreakdownModel.fromJson(
      (_get(json, ['by_type', 'byType']) as Map<String, dynamic>?) ?? {},
    ),
    attendanceRate: _asDouble(
      _get(json, ['attendance_rate', 'attendanceRate']),
    ),
  );
  final int totalSessions;
  final List<WeeklySessionModel> byWeek;
  final List<MentorSessionModel> byMentor;
  final List<LocationSessionModel> byLocation;
  final SessionTypeBreakdownModel byType;
  final double attendanceRate;

  Map<String, dynamic> toJson() => {
    'total_sessions': totalSessions,
    'by_week': byWeek.map((w) => w.toJson()).toList(),
    'by_mentor': byMentor.map((m) => m.toJson()).toList(),
    'by_location': byLocation.map((l) => l.toJson()).toList(),
    'by_type': byType.toJson(),
    'attendance_rate': attendanceRate,
  };
}

class WeeklySessionModel {
  WeeklySessionModel({
    required this.weekStart,
    required this.count,
    required this.totalHours,
  });

  factory WeeklySessionModel.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    return WeeklySessionModel(
      weekStart: _asDateTime(_get(json, ['week_start', 'weekStart'])) ?? now,
      count: _asInt(_get(json, ['count'])),
      totalHours: _asDouble(_get(json, ['total_hours', 'totalHours'])),
    );
  }
  final DateTime weekStart;
  final int count;
  final double totalHours;

  Map<String, dynamic> toJson() => {
    'week_start': weekStart.toIso8601String(),
    'count': count,
    'total_hours': totalHours,
  };
}

class MentorSessionModel {
  MentorSessionModel({
    required this.mentorId,
    required this.mentorName,
    required this.sessions,
    required this.hours,
  });

  factory MentorSessionModel.fromJson(
    Map<String, dynamic> json,
  ) => MentorSessionModel(
    mentorId: _asString(_get(json, ['mentor_id', 'id']), fallback: 'unknown'),
    mentorName: _asString(
      _get(json, ['mentor_name', 'mentorName', 'display_name', 'displayName']),
      fallback: tr('admin.unknown_mentor'),
    ),
    sessions: _asInt(_get(json, ['sessions'])),
    hours: _asDouble(_get(json, ['hours'])),
  );
  final String mentorId;
  final String mentorName;
  final int sessions;
  final double hours;

  Map<String, dynamic> toJson() => {
    'mentor_id': mentorId,
    'mentor_name': mentorName,
    'sessions': sessions,
    'hours': hours,
  };
}

class LocationSessionModel {
  LocationSessionModel({
    required this.location,
    required this.sessions,
    this.latitude,
    this.longitude,
  });

  factory LocationSessionModel.fromJson(Map<String, dynamic> json) =>
      LocationSessionModel(
        location: _asString(
          json['location'],
          fallback: tr('admin.unknown_location'),
        ),
        sessions: _asInt(_get(json, ['sessions'])),
        latitude: _get(json, ['latitude']) == null
            ? null
            : _asDouble(_get(json, ['latitude'])),
        longitude: _get(json, ['longitude']) == null
            ? null
            : _asDouble(_get(json, ['longitude'])),
      );
  final String location;
  final int sessions;
  final double? latitude;
  final double? longitude;

  Map<String, dynamic> toJson() => {
    'location': location,
    'sessions': sessions,
    'latitude': latitude,
    'longitude': longitude,
  };
}

class SessionTypeBreakdownModel {
  SessionTypeBreakdownModel({required this.inPerson, required this.remote});

  factory SessionTypeBreakdownModel.fromJson(Map<String, dynamic> json) =>
      SessionTypeBreakdownModel(
        inPerson: _asInt(_get(json, ['in_person', 'inPerson'])),
        remote: _asInt(_get(json, ['remote'])),
      );
  final int inPerson;
  final int remote;

  Map<String, dynamic> toJson() => {'in_person': inPerson, 'remote': remote};

  int get total => inPerson + remote;
}

// ===================================================================
// ADMIN ANALYTICS KPIs
// ===================================================================

class AdminAnalyticsModel {
  AdminAnalyticsModel({
    required this.activeMentors28d,
    required this.totalMentors,
    required this.certifiedMentors,
    required this.totalMentees,
    required this.reportsThisMonth,
    required this.totalReports,
    required this.reportSubmissionRate,
    required this.dropoutRisksPending,
    required this.pendingRisks,
    required this.approvalRate,
  });

  factory AdminAnalyticsModel.fromJson(Map<String, dynamic> json) =>
      AdminAnalyticsModel(
        activeMentors28d: _asInt(
          _get(json, ['active_mentors_28d', 'activeMentors28d']),
        ),
        totalMentors: _asInt(_get(json, ['total_mentors', 'totalMentors'])),
        certifiedMentors: _asInt(
          _get(json, ['certified_mentors', 'certifiedMentors']),
        ),
        totalMentees: _asInt(_get(json, ['total_mentees', 'totalMentees'])),
        reportsThisMonth: _asInt(
          _get(json, ['reports_this_month', 'reportsThisMonth']),
        ),
        totalReports: _asInt(_get(json, ['total_reports', 'totalReports'])),
        reportSubmissionRate: _asDouble(
          _get(json, ['report_submission_rate', 'reportSubmissionRate']),
        ),
        dropoutRisksPending: _asInt(
          _get(json, ['dropout_risks_pending', 'dropoutRisksPending']),
        ),
        pendingRisks: _asInt(_get(json, ['pending_risks', 'pendingRisks'])),
        approvalRate: _asDouble(_get(json, ['approval_rate', 'approvalRate'])),
      );

  final int activeMentors28d;
  final int totalMentors;
  final int certifiedMentors;
  final int totalMentees;
  final int reportsThisMonth;
  final int totalReports;
  final double reportSubmissionRate;
  final int dropoutRisksPending;
  final int pendingRisks;
  final double approvalRate;
}

class AdminIssuedCertificateModel {
  const AdminIssuedCertificateModel({
    required this.id,
    required this.certificateNumber,
    required this.recipientName,
    required this.courseId,
    required this.courseTitle,
    required this.scorePercent,
    required this.issuedAt,
    required this.accessUrl,
    required this.verifyUrl,
    required this.issuanceSource,
    required this.userId,
    required this.status,
    this.recipientPhotoUrl = '',
    this.recipientCity = '',
    this.mentorName = '',
  });

  factory AdminIssuedCertificateModel.fromJson(
    Map<String, dynamic> json,
  ) => AdminIssuedCertificateModel(
    id: _asString(json['id']),
    certificateNumber: _asString(
      _get(json, ['certificate_number', 'certificateNumber']),
    ),
    recipientName: _asString(_get(json, ['recipient_name', 'recipientName'])),
    courseId: _asString(_get(json, ['course_id', 'courseId'])),
    courseTitle: _asString(_get(json, ['course_title', 'courseTitle'])),
    scorePercent: () {
      final raw = _get(json, ['score_percent', 'scorePercent']);
      if (raw == null) return null;
      return _asInt(raw);
    }(),
    issuedAt: _asString(_get(json, ['issued_at', 'issuedAt'])),
    accessUrl: _asString(_get(json, ['access_url', 'accessUrl'])),
    verifyUrl: _asString(_get(json, ['verify_url', 'verifyUrl'])),
    issuanceSource: _asString(
      _get(json, ['issuance_source', 'issuanceSource']),
      fallback: 'ADMIN_MANUAL',
    ),
    userId: () {
      final raw = _get(json, ['user_id', 'userId']);
      if (raw == null) return null;
      final value = raw.toString().trim();
      return value.isEmpty ? null : value;
    }(),
    status: _asString(json['status'], fallback: 'ACTIVE'),
    recipientPhotoUrl: _asString(
      _get(json, ['recipient_photo_url', 'recipientPhotoUrl']),
    ),
    recipientCity: _asString(_get(json, ['recipient_city', 'recipientCity'])),
    mentorName: _asString(_get(json, ['mentor_name', 'mentorName'])),
  );

  final String id;
  final String certificateNumber;
  final String recipientName;
  final String courseId;
  final String courseTitle;
  final int? scorePercent;
  final String issuedAt;
  final String accessUrl;
  final String verifyUrl;
  final String issuanceSource;
  final String? userId;
  final String status;
  final String recipientPhotoUrl;
  final String recipientCity;
  final String mentorName;
}

/// One step taken on a risk flag (follow-up, intervention, resolution).
class RiskEventModel {
  const RiskEventModel({
    required this.progress,
    required this.notes,
    required this.authorName,
    required this.createdAt,
  });

  factory RiskEventModel.fromJson(Map<String, dynamic> json) => RiskEventModel(
    progress: _asString(
      _get(json, ['progress']),
      fallback: 'OPEN',
    ).toUpperCase(),
    notes: _asString(_get(json, ['notes'])),
    authorName: _asString(_get(json, ['author_name', 'authorName'])),
    createdAt:
        _asDateTime(_get(json, ['created_at', 'createdAt'])) ?? DateTime.now(),
  );

  final String progress;
  final String notes;
  final String authorName;
  final DateTime createdAt;
}
