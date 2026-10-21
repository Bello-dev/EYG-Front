/// Backend-aligned LMS models.
library;

class CourseModel {
  const CourseModel({
    required this.id,
    required this.title,
    this.description,
    this.minGlobalProgress = 65,
    this.minPassScore = 80,
    this.rewardGerms = 0,
    this.isCertificationCourse = false,
    this.isPublished = true,
    this.sectionCount = 0,
    this.moduleCount = 0,
    this.sections = const [],
    required this.createdAt,
  });

  factory CourseModel.fromJson(Map<String, dynamic> json) => CourseModel(
    id: json['id'] as String,
    title: json['title'] as String,
    description: json['description'] as String?,
    minGlobalProgress:
        (json['min_global_progress'] as num?)?.toInt() ??
        (json['minGlobalProgress'] as num?)?.toInt() ??
        65,
    minPassScore:
        (json['min_pass_score'] as num?)?.toInt() ??
        (json['minPassScore'] as num?)?.toInt() ??
        80,
    rewardGerms:
        (json['reward_germs'] as num?)?.toInt() ??
        (json['rewardGerms'] as num?)?.toInt() ??
        0,
    isCertificationCourse:
        json['is_certification_course'] as bool? ??
        json['isCertificationCourse'] as bool? ??
        false,
    isPublished:
        json['is_published'] as bool? ?? json['isPublished'] as bool? ?? true,
    sectionCount:
        (json['section_count'] as num?)?.toInt() ??
        (json['sectionCount'] as num?)?.toInt() ??
        0,
    moduleCount:
        (json['module_count'] as num?)?.toInt() ??
        (json['moduleCount'] as num?)?.toInt() ??
        0,
    sections:
        (json['sections'] as List<dynamic>?)
            ?.map(
              (value) => SectionModel.fromJson(value as Map<String, dynamic>),
            )
            .toList() ??
        const [],
    createdAt: (json['created_at'] ?? json['createdAt']) != null
        ? DateTime.parse((json['created_at'] ?? json['createdAt']) as String)
        : DateTime.now(),
  );
  final String id;
  final String title;
  final String? description;
  final int minGlobalProgress;
  final int minPassScore;
  final int rewardGerms;
  final bool isCertificationCourse;
  final bool isPublished;
  final int sectionCount;
  final int moduleCount;
  final List<SectionModel> sections;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'min_global_progress': minGlobalProgress,
    'min_pass_score': minPassScore,
    'reward_germs': rewardGerms,
    'is_certification_course': isCertificationCourse,
    'is_published': isPublished,
    'section_count': sectionCount,
    'module_count': moduleCount,
    'sections': sections.map((section) => section.toJson()).toList(),
    'created_at': createdAt.toIso8601String(),
  };

  @override
  String toString() => 'CourseModel(id: $id, title: $title)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is CourseModel && other.id == id);

  @override
  int get hashCode => id.hashCode;
}

class SectionModel {
  const SectionModel({
    required this.id,
    required this.title,
    this.description,
    this.orderIndex = 0,
    this.moduleCount = 0,
    this.modules = const [],
    this.quiz,
  });

  factory SectionModel.fromJson(Map<String, dynamic> json) => SectionModel(
    id: json['id'] as String,
    title: json['title'] as String,
    description: json['description'] as String?,
    orderIndex:
        (json['order_index'] as num?)?.toInt() ??
        (json['orderIndex'] as num?)?.toInt() ??
        0,
    moduleCount:
        (json['module_count'] as num?)?.toInt() ??
        (json['moduleCount'] as num?)?.toInt() ??
        0,
    modules:
        (json['modules'] as List<dynamic>?)
            ?.map(
              (value) => ModuleModel.fromJson(value as Map<String, dynamic>),
            )
            .toList() ??
        const [],
    quiz: _parseOptionalQuiz(json['quiz']),
  );
  final String id;
  final String title;
  final String? description;
  final int orderIndex;
  final int moduleCount;
  final List<ModuleModel> modules;
  final QuizModel? quiz;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'order_index': orderIndex,
    'module_count': moduleCount,
    'modules': modules.map((module) => module.toJson()).toList(),
    'quiz': quiz?.toJson(),
  };
}

class ModuleModel {
  const ModuleModel({
    required this.id,
    required this.title,
    required this.type,
    this.contentFileUrl,
    this.assetProvider,
    this.assetStatus,
    this.originalFilename,
    this.mimeType,
    this.externalAssetId,
    this.externalLibraryId,
    this.thumbnailUrl,
    this.accessType,
    this.accessUrl,
    this.offlineAccessType,
    this.offlineAccessUrl,
    this.offlineResolution,
    this.expiresAt,
    this.streamVideoId,
    this.streamLibraryId,
    this.textContent,
    this.fileSize = 0,
    this.fileHash,
    this.orderIndex = 0,
    this.durationMinutes,
  });

  factory ModuleModel.fromJson(Map<String, dynamic> json) => ModuleModel(
    id: json['id'] as String,
    title: json['title'] as String,
    type: json['type'] as String? ?? 'TEXT_ARTICLE',
    contentFileUrl:
        json['content_file_url'] as String? ??
        json['contentFileUrl'] as String? ??
        json['content_file'] as String? ??
        json['contentFile'] as String?,
    assetProvider:
        json['asset_provider'] as String? ?? json['assetProvider'] as String?,
    assetStatus:
        json['asset_status'] as String? ?? json['assetStatus'] as String?,
    originalFilename:
        json['original_filename'] as String? ??
        json['originalFilename'] as String?,
    mimeType: json['mime_type'] as String? ?? json['mimeType'] as String?,
    externalAssetId:
        json['external_asset_id'] as String? ??
        json['externalAssetId'] as String?,
    externalLibraryId:
        json['external_library_id'] as String? ??
        json['externalLibraryId'] as String?,
    thumbnailUrl:
        json['thumbnail_url'] as String? ?? json['thumbnailUrl'] as String?,
    accessType: json['access_type'] as String? ?? json['accessType'] as String?,
    accessUrl: json['access_url'] as String? ?? json['accessUrl'] as String?,
    offlineAccessType:
        json['offline_access_type'] as String? ??
        json['offlineAccessType'] as String?,
    offlineAccessUrl:
        json['offline_access_url'] as String? ??
        json['offlineAccessUrl'] as String?,
    offlineResolution:
        json['offline_resolution'] as String? ??
        json['offlineResolution'] as String?,
    expiresAt: _parseEpochOrIsoDate(json['expires_at'] ?? json['expiresAt']),
    streamVideoId:
        json['stream_video_id'] as String? ?? json['streamVideoId'] as String?,
    streamLibraryId:
        json['stream_library_id'] as String? ??
        json['streamLibraryId'] as String?,
    textContent:
        json['text_content'] as String? ?? json['textContent'] as String?,
    fileSize:
        (json['file_size'] as num?)?.toInt() ??
        (json['fileSize'] as num?)?.toInt() ??
        0,
    fileHash: json['file_hash'] as String? ?? json['fileHash'] as String?,
    orderIndex:
        (json['order_index'] as num?)?.toInt() ??
        (json['orderIndex'] as num?)?.toInt() ??
        0,
    durationMinutes:
        (json['duration_minutes'] as num?)?.toInt() ??
        (json['durationMinutes'] as num?)?.toInt(),
  );
  final String id;
  final String title;
  final String type;
  final String? contentFileUrl;
  final String? assetProvider;
  final String? assetStatus;
  final String? originalFilename;
  final String? mimeType;
  final String? externalAssetId;
  final String? externalLibraryId;
  final String? thumbnailUrl;
  final String? accessType;
  final String? accessUrl;
  final String? offlineAccessType;
  final String? offlineAccessUrl;
  final String? offlineResolution;
  final DateTime? expiresAt;
  final String? streamVideoId;
  final String? streamLibraryId;
  final String? textContent;
  final int fileSize;
  final String? fileHash;
  final int orderIndex;
  final int? durationMinutes;

  String? get resourceUrl {
    final signedUrl = accessUrl?.trim();
    if (signedUrl != null && signedUrl.isNotEmpty) {
      return signedUrl;
    }
    final directUrl = contentFileUrl?.trim();
    if (directUrl != null && directUrl.isNotEmpty) {
      return directUrl;
    }
    return null;
  }

  bool get hasFile => resourceUrl != null && resourceUrl!.isNotEmpty;

  String? get offlineResourceUrl {
    final value = offlineAccessUrl?.trim();
    return value == null || value.isEmpty ? null : value;
  }

  bool get usesSignedEmbed =>
      accessType == 'signed_embed' ||
      accessType == 'embed' ||
      resourceUrl?.contains('/embed/') == true;

  bool get isAssetReady {
    final status = assetStatus?.toUpperCase();
    return status == null ||
        status.isEmpty ||
        status == 'READY' ||
        status == 'COMPLETED';
  }

  bool get isAssetProcessing {
    final status = assetStatus?.toUpperCase();
    return status == 'PENDING_UPLOAD' ||
        status == 'UPLOADED' ||
        status == 'PROCESSING';
  }

  String get unavailableContentMessageKey {
    if (type == 'VIDEO_MP4' && isAssetProcessing) {
      return 'training.module_secure_video_processing';
    }
    if (type == 'PDF_DOC' && !isAssetReady) {
      return 'training.module_pdf_not_ready';
    }
    return 'training.module_no_file_url';
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'type': type,
    'content_file_url': contentFileUrl,
    'asset_provider': assetProvider,
    'asset_status': assetStatus,
    'original_filename': originalFilename,
    'mime_type': mimeType,
    'external_asset_id': externalAssetId,
    'external_library_id': externalLibraryId,
    'thumbnail_url': thumbnailUrl,
    'access_type': accessType,
    'access_url': accessUrl,
    'offline_access_type': offlineAccessType,
    'offline_access_url': offlineAccessUrl,
    'offline_resolution': offlineResolution,
    'expires_at': expiresAt?.toIso8601String(),
    'stream_video_id': streamVideoId,
    'stream_library_id': streamLibraryId,
    'text_content': textContent,
    'file_size': fileSize,
    'file_hash': fileHash,
    'order_index': orderIndex,
    'duration_minutes': durationMinutes,
  };
}

DateTime? _parseEpochOrIsoDate(dynamic value) {
  if (value == null) {
    return null;
  }
  if (value is int) {
    return DateTime.fromMillisecondsSinceEpoch(value * 1000);
  }
  if (value is num) {
    return DateTime.fromMillisecondsSinceEpoch(value.toInt() * 1000);
  }
  return DateTime.tryParse(value.toString());
}

QuizModel? _parseOptionalQuiz(dynamic value) {
  if (value is! Map<String, dynamic>) {
    return null;
  }
  final id = value['id'];
  if (id == null || id.toString().isEmpty) {
    return null;
  }
  return QuizModel.fromJson(value);
}

class QuizModel {
  const QuizModel({
    required this.id,
    required this.quizType,
    required this.quizTypeDisplay,
    this.minPassScore = 80,
    this.questionCount = 0,
    this.questions = const [],
  });

  factory QuizModel.fromJson(Map<String, dynamic> json) => QuizModel(
    id: json['id'] as String,
    quizType:
        json['quiz_type'] as String? ??
        json['quizType'] as String? ??
        'SECTION',
    quizTypeDisplay:
        json['quiz_type_display'] as String? ??
        json['quizTypeDisplay'] as String? ??
        '',
    minPassScore:
        (json['min_pass_score'] as num?)?.toInt() ??
        (json['minPassScore'] as num?)?.toInt() ??
        80,
    questionCount:
        (json['question_count'] as num?)?.toInt() ??
        (json['questionCount'] as num?)?.toInt() ??
        0,
    questions:
        (json['questions'] as List<dynamic>?)
            ?.map(
              (value) =>
                  QuizQuestionModel.fromJson(value as Map<String, dynamic>),
            )
            .toList() ??
        const [],
  );
  final String id;
  final String quizType;
  final String quizTypeDisplay;
  final int minPassScore;
  final int questionCount;
  final List<QuizQuestionModel> questions;

  bool get isFinal => quizType == 'FINAL';

  Map<String, dynamic> toJson() => {
    'id': id,
    'quiz_type': quizType,
    'quiz_type_display': quizTypeDisplay,
    'min_pass_score': minPassScore,
    'question_count': questionCount,
    'questions': questions.map((question) => question.toJson()).toList(),
  };
}

class QuizQuestionModel {
  const QuizQuestionModel({
    required this.id,
    required this.questionText,
    required this.optionA,
    required this.optionB,
    required this.optionC,
    required this.optionD,
    this.orderIndex = 0,
    this.durationSeconds = 40,
  });

  factory QuizQuestionModel.fromJson(
    Map<String, dynamic> json,
  ) => QuizQuestionModel(
    id: json['id'] as String,
    questionText:
        json['questionText'] as String? ?? json['question'] as String? ?? '',
    optionA: json['option_a'] as String? ?? json['optionA'] as String? ?? '',
    optionB: json['option_b'] as String? ?? json['optionB'] as String? ?? '',
    optionC: json['option_c'] as String? ?? json['optionC'] as String? ?? '',
    optionD: json['option_d'] as String? ?? json['optionD'] as String? ?? '',
    orderIndex:
        (json['order_index'] as num?)?.toInt() ??
        (json['orderIndex'] as num?)?.toInt() ??
        0,
    durationSeconds:
        (json['duration_seconds'] as num?)?.toInt() ??
        (json['durationSeconds'] as num?)?.toInt() ??
        40,
  );
  final String id;
  final String questionText;
  final String optionA;
  final String optionB;
  final String optionC;
  final String optionD;
  final int orderIndex;
  final int durationSeconds;

  String get question => questionText;

  List<MapEntry<String, String>> get options => [
    MapEntry('A', optionA),
    MapEntry('B', optionB),
    MapEntry('C', optionC),
    MapEntry('D', optionD),
  ];

  Map<String, dynamic> toJson() => {
    'id': id,
    'question_text': questionText,
    'option_a': optionA,
    'option_b': optionB,
    'option_c': optionC,
    'option_d': optionD,
    'order_index': orderIndex,
    'duration_seconds': durationSeconds,
  };
}

class ProgressTrackingModel {
  const ProgressTrackingModel({
    required this.courseId,
    required this.totalModules,
    required this.completedModules,
    required this.progressPercent,
    required this.sectionProgress,
    required this.sectionQuizzesPassed,
    required this.sectionNames,
    required this.finalQuizUnlocked,
    required this.finalQuizPassed,
    required this.lastUpdated,
  });

  factory ProgressTrackingModel.fromJson(Map<String, dynamic> json) =>
      ProgressTrackingModel(
        courseId:
            json['course'] as String? ??
            json['course_id'] as String? ??
            json['courseId'] as String? ??
            '',
        totalModules:
            (json['total_modules'] as num?)?.toInt() ??
            (json['totalModules'] as num?)?.toInt() ??
            0,
        completedModules:
            (json['completed_modules'] as num?)?.toInt() ??
            (json['completedModules'] as num?)?.toInt() ??
            0,
        progressPercent:
            (json['progress_percent'] as num?)?.toDouble() ??
            (json['progressPercent'] as num?)?.toDouble() ??
            0,
        sectionProgress: _readIntMap(
          json['section_progress'] ?? json['sectionProgress'],
        ),
        sectionQuizzesPassed: _readBoolMap(
          json['section_quizzes_passed'] ?? json['sectionQuizzesPassed'],
        ),
        sectionNames: _readStringMap(
          json['section_names'] ?? json['sectionNames'],
        ),
        finalQuizUnlocked:
            json['final_quiz_unlocked'] as bool? ??
            json['finalQuizUnlocked'] as bool? ??
            false,
        finalQuizPassed:
            json['final_quiz_passed'] as bool? ??
            json['finalQuizPassed'] as bool? ??
            false,
        lastUpdated: (json['last_updated'] ?? json['lastUpdated']) != null
            ? DateTime.parse(
                (json['last_updated'] ?? json['lastUpdated']) as String,
              )
            : DateTime.now(),
      );
  final String courseId;
  final int totalModules;
  final int completedModules;
  final double progressPercent;
  final Map<String, int> sectionProgress;
  final Map<String, bool> sectionQuizzesPassed;
  final Map<String, String> sectionNames;
  final bool finalQuizUnlocked;
  final bool finalQuizPassed;
  final DateTime lastUpdated;

  static Map<String, int> _readIntMap(dynamic value) {
    if (value is Map) {
      return value.map(
        (key, item) => MapEntry(key.toString(), (item as num?)?.toInt() ?? 0),
      );
    }
    return const {};
  }

  static Map<String, bool> _readBoolMap(dynamic value) {
    if (value is Map) {
      return value.map(
        (key, item) => MapEntry(key.toString(), item as bool? ?? false),
      );
    }
    return const {};
  }

  static Map<String, String> _readStringMap(dynamic value) {
    if (value is Map) {
      return value.map(
        (key, item) => MapEntry(key.toString(), item?.toString() ?? ''),
      );
    }
    return const {};
  }

  Map<String, dynamic> toJson() => {
    'course': courseId,
    'total_modules': totalModules,
    'completed_modules': completedModules,
    'progress_percent': progressPercent,
    'section_progress': sectionProgress,
    'section_quizzes_passed': sectionQuizzesPassed,
    'section_names': sectionNames,
    'final_quiz_unlocked': finalQuizUnlocked,
    'final_quiz_passed': finalQuizPassed,
    'last_updated': lastUpdated.toIso8601String(),
  };

  ProgressTrackingModel copyWith({
    String? courseId,
    int? totalModules,
    int? completedModules,
    double? progressPercent,
    Map<String, int>? sectionProgress,
    Map<String, bool>? sectionQuizzesPassed,
    Map<String, String>? sectionNames,
    bool? finalQuizUnlocked,
    bool? finalQuizPassed,
    DateTime? lastUpdated,
  }) => ProgressTrackingModel(
    courseId: courseId ?? this.courseId,
    totalModules: totalModules ?? this.totalModules,
    completedModules: completedModules ?? this.completedModules,
    progressPercent: progressPercent ?? this.progressPercent,
    sectionProgress: sectionProgress ?? this.sectionProgress,
    sectionQuizzesPassed: sectionQuizzesPassed ?? this.sectionQuizzesPassed,
    sectionNames: sectionNames ?? this.sectionNames,
    finalQuizUnlocked: finalQuizUnlocked ?? this.finalQuizUnlocked,
    finalQuizPassed: finalQuizPassed ?? this.finalQuizPassed,
    lastUpdated: lastUpdated ?? this.lastUpdated,
  );
}

class ModuleProgressModel {
  const ModuleProgressModel({
    required this.id,
    required this.moduleId,
    required this.moduleTitle,
    required this.moduleType,
    required this.isCompleted,
    required this.completionStatus,
    required this.lastPositionSeconds,
    required this.durationSeconds,
    required this.timeSpentSeconds,
    required this.lastPageViewed,
    required this.totalPages,
    required this.pagesViewed,
    required this.scrollPercent,
    required this.firstAccessedAt,
    required this.lastAccessedAt,
  });

  factory ModuleProgressModel.fromJson(
    Map<String, dynamic> json,
  ) => ModuleProgressModel(
    id: json['id'] as String,
    moduleId: json['module'] as String? ?? json['moduleId'] as String? ?? '',
    moduleTitle:
        json['module_title'] as String? ?? json['moduleTitle'] as String? ?? '',
    moduleType:
        json['module_type'] as String? ?? json['moduleType'] as String? ?? '',
    isCompleted:
        json['is_completed'] as bool? ?? json['isCompleted'] as bool? ?? false,
    completionStatus:
        json['completion_status'] as String? ??
        json['completionStatus'] as String? ??
        '',
    lastPositionSeconds:
        (json['last_position_seconds'] as num?)?.toInt() ??
        (json['lastPositionSeconds'] as num?)?.toInt() ??
        0,
    durationSeconds:
        (json['duration_seconds'] as num?)?.toInt() ??
        (json['durationSeconds'] as num?)?.toInt() ??
        0,
    timeSpentSeconds:
        (json['time_spent_seconds'] as num?)?.toInt() ??
        (json['timeSpentSeconds'] as num?)?.toInt() ??
        0,
    lastPageViewed:
        (json['last_page_viewed'] as num?)?.toInt() ??
        (json['lastPageViewed'] as num?)?.toInt() ??
        0,
    totalPages:
        (json['total_pages'] as num?)?.toInt() ??
        (json['totalPages'] as num?)?.toInt() ??
        0,
    pagesViewed:
        (json['pages_viewed'] as List<dynamic>?)
            ?.map((value) => (value as num?)?.toInt() ?? 0)
            .toList() ??
        const [],
    scrollPercent:
        (json['scroll_percent'] as num?)?.toDouble() ??
        (json['scrollPercent'] as num?)?.toDouble() ??
        0,
    firstAccessedAt:
        (json['first_accessed_at'] ?? json['firstAccessedAt']) != null
        ? DateTime.parse(
            (json['first_accessed_at'] ?? json['firstAccessedAt']) as String,
          )
        : null,
    lastAccessedAt: (json['last_accessed_at'] ?? json['lastAccessedAt']) != null
        ? DateTime.parse(
            (json['last_accessed_at'] ?? json['lastAccessedAt']) as String,
          )
        : null,
  );

  final String id;
  final String moduleId;
  final String moduleTitle;
  final String moduleType;
  final bool isCompleted;
  final String completionStatus;
  final int lastPositionSeconds;
  final int durationSeconds;
  final int timeSpentSeconds;
  final int lastPageViewed;
  final int totalPages;
  final List<int> pagesViewed;
  final double scrollPercent;
  final DateTime? firstAccessedAt;
  final DateTime? lastAccessedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'module': moduleId,
    'module_title': moduleTitle,
    'module_type': moduleType,
    'is_completed': isCompleted,
    'completion_status': completionStatus,
    'last_position_seconds': lastPositionSeconds,
    'duration_seconds': durationSeconds,
    'time_spent_seconds': timeSpentSeconds,
    'last_page_viewed': lastPageViewed,
    'total_pages': totalPages,
    'pages_viewed': pagesViewed,
    'scroll_percent': scrollPercent,
    'first_accessed_at': firstAccessedAt?.toIso8601String(),
    'last_accessed_at': lastAccessedAt?.toIso8601String(),
  };

  ModuleProgressModel copyWith({
    String? id,
    String? moduleId,
    String? moduleTitle,
    String? moduleType,
    bool? isCompleted,
    String? completionStatus,
    int? lastPositionSeconds,
    int? durationSeconds,
    int? timeSpentSeconds,
    int? lastPageViewed,
    int? totalPages,
    List<int>? pagesViewed,
    double? scrollPercent,
    DateTime? firstAccessedAt,
    DateTime? lastAccessedAt,
  }) => ModuleProgressModel(
    id: id ?? this.id,
    moduleId: moduleId ?? this.moduleId,
    moduleTitle: moduleTitle ?? this.moduleTitle,
    moduleType: moduleType ?? this.moduleType,
    isCompleted: isCompleted ?? this.isCompleted,
    completionStatus: completionStatus ?? this.completionStatus,
    lastPositionSeconds: lastPositionSeconds ?? this.lastPositionSeconds,
    durationSeconds: durationSeconds ?? this.durationSeconds,
    timeSpentSeconds: timeSpentSeconds ?? this.timeSpentSeconds,
    lastPageViewed: lastPageViewed ?? this.lastPageViewed,
    totalPages: totalPages ?? this.totalPages,
    pagesViewed: pagesViewed ?? this.pagesViewed,
    scrollPercent: scrollPercent ?? this.scrollPercent,
    firstAccessedAt: firstAccessedAt ?? this.firstAccessedAt,
    lastAccessedAt: lastAccessedAt ?? this.lastAccessedAt,
  );
}

class QuizAttemptModel {
  const QuizAttemptModel({
    required this.id,
    required this.quizId,
    required this.sectionId,
    required this.courseId,
    required this.scorePercent,
    required this.passed,
    required this.answers,
    required this.createdAt,
    this.pendingSync = false,
  });

  factory QuizAttemptModel.fromJson(
    Map<String, dynamic> json,
  ) => QuizAttemptModel(
    id: json['id'] as String,
    quizId: json['quiz'] as String? ?? json['quizId'] as String? ?? '',
    sectionId: json['section'] as String?,
    courseId: json['course'] as String? ?? json['courseId'] as String? ?? '',
    scorePercent:
        (json['score_percent'] as num?)?.toInt() ??
        (json['scorePercent'] as num?)?.toInt() ??
        0,
    passed: json['passed'] as bool? ?? false,
    answers:
        (json['answers'] as Map?)?.map(
          (key, value) => MapEntry(key.toString(), value.toString()),
        ) ??
        const {},
    createdAt: (json['created_at'] ?? json['createdAt']) != null
        ? DateTime.parse((json['created_at'] ?? json['createdAt']) as String)
        : DateTime.now(),
    pendingSync:
        json['pending_sync'] as bool? ?? json['pendingSync'] as bool? ?? false,
  );
  final String id;
  final String quizId;
  final String? sectionId;
  final String courseId;
  final int scorePercent;
  final bool passed;
  final Map<String, String> answers;
  final DateTime createdAt;
  final bool pendingSync;

  Map<String, dynamic> toJson() => {
    'id': id,
    'quiz': quizId,
    'section': sectionId,
    'course': courseId,
    'score_percent': scorePercent,
    'passed': passed,
    'answers': answers,
    'created_at': createdAt.toIso8601String(),
    'pending_sync': pendingSync,
  };
}

class CertificateModel {
  const CertificateModel({
    required this.id,
    required this.certificateNumber,
    required this.courseId,
    required this.courseTitle,
    required this.status,
    this.accessUrl,
    this.verifyUrl,
    required this.createdAt,
  });

  factory CertificateModel.fromJson(
    Map<String, dynamic> json,
  ) => CertificateModel(
    id: json['id'] as String,
    certificateNumber:
        json['certificate_number'] as String? ??
        json['certificateNumber'] as String? ??
        '',
    courseId: json['course'] as String? ?? json['courseId'] as String? ?? '',
    courseTitle:
        json['course_title'] as String? ?? json['courseTitle'] as String? ?? '',
    status: json['status'] as String? ?? '',
    accessUrl: json['access_url'] as String? ?? json['accessUrl'] as String?,
    verifyUrl: json['verify_url'] as String? ?? json['verifyUrl'] as String?,
    createdAt: (json['created_at'] ?? json['createdAt']) != null
        ? DateTime.parse((json['created_at'] ?? json['createdAt']) as String)
        : DateTime.now(),
  );
  final String id;
  final String certificateNumber;
  final String courseId;
  final String courseTitle;
  final String status;
  final String? accessUrl;
  final String? verifyUrl;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'certificate_number': certificateNumber,
    'course': courseId,
    'course_title': courseTitle,
    'status': status,
    'access_url': accessUrl,
    'verify_url': verifyUrl,
    'created_at': createdAt.toIso8601String(),
  };
}
