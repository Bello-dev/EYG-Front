/// Course Model
///
/// Matches the Django backend `/training/courses/` response.
/// Note: The list endpoint returns course summaries (module_count instead of modules list).
/// Use getCourseDetail() to fetch full course with modules.
class CourseModel {
  /// UUID
  final String id;

  /// Course title
  final String title;

  /// Course description
  final String? description;

  /// Minimum passing score (%)
  final int minPassScore;

  /// Reward germs for completing course
  final int rewardGerms;

  /// Whether this is a certification course
  final bool isCertificationCourse;

  /// Whether the course is published
  final bool isPublished;

  /// Number of modules in this course
  final int moduleCount;

  /// Total number of quiz questions
  final int questionCount;

  /// Ordered list of modules (only populated by getCourseDetail)
  final List<ModuleModel> modules;

  /// Course completion percentage (0-100) - user-specific
  final int? completionPercent;

  /// Whether the user has completed this course - user-specific
  final bool? isCompleted;

  /// When the course was created
  final DateTime createdAt;

  const CourseModel({
    required this.id,
    required this.title,
    this.description,
    this.minPassScore = 70,
    this.rewardGerms = 0,
    this.isCertificationCourse = false,
    this.isPublished = true,
    this.moduleCount = 0,
    this.questionCount = 0,
    this.modules = const [],
    this.completionPercent,
    this.isCompleted,
    required this.createdAt,
  });

  factory CourseModel.fromJson(Map<String, dynamic> json) {
    return CourseModel(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String?,
      minPassScore: json['min_pass_score'] as int? ?? 70,
      rewardGerms: json['reward_germs'] as int? ?? 0,
      isCertificationCourse: json['is_certification_course'] as bool? ?? false,
      isPublished: json['is_published'] as bool? ?? true,
      moduleCount: json['module_count'] as int? ?? 0,
      questionCount: json['question_count'] as int? ?? 0,
      modules:
          (json['modules'] as List<dynamic>?)
              ?.map((e) => ModuleModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      completionPercent:
          json['completionPercent'] as int? ??
          json['completion_percent'] as int?,
      isCompleted:
          json['isCompleted'] as bool? ?? json['is_completed'] as bool?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'min_pass_score': minPassScore,
    'reward_germs': rewardGerms,
    'is_certification_course': isCertificationCourse,
    'is_published': isPublished,
    'module_count': moduleCount,
    'question_count': questionCount,
    'modules': modules.map((m) => m.toJson()).toList(),
    'completionPercent': completionPercent,
    'isCompleted': isCompleted,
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

/// Module within a course
class ModuleModel {
  final String id;
  final String title;
  final String? description;
  final int order;
  final List<LessonModel> lessons;
  final List<QuizQuestionModel> quizQuestions;

  const ModuleModel({
    required this.id,
    required this.title,
    this.description,
    this.order = 0,
    this.lessons = const [],
    this.quizQuestions = const [],
  });

  factory ModuleModel.fromJson(Map<String, dynamic> json) {
    return ModuleModel(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String?,
      order: json['order'] as int? ?? 0,
      lessons:
          (json['lessons'] as List<dynamic>?)
              ?.map((e) => LessonModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      quizQuestions:
          (json['quizQuestions'] as List<dynamic>?)
              ?.map(
                (e) => QuizQuestionModel.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'order': order,
    'lessons': lessons.map((l) => l.toJson()).toList(),
    'quizQuestions': quizQuestions.map((q) => q.toJson()).toList(),
  };
}

/// Lesson within a module
class LessonModel {
  final String id;
  final String title;
  final String? content;
  final String? videoUrl;
  final int order;

  const LessonModel({
    required this.id,
    required this.title,
    this.content,
    this.videoUrl,
    this.order = 0,
  });

  factory LessonModel.fromJson(Map<String, dynamic> json) {
    return LessonModel(
      id: json['id'] as String,
      title: json['title'] as String,
      content: json['content'] as String?,
      videoUrl: json['videoUrl'] as String?,
      order: json['order'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'content': content,
    'videoUrl': videoUrl,
    'order': order,
  };
}

/// Quiz question (multiple-choice A/B/C/D)
class QuizQuestionModel {
  final String id;
  final String question;
  final String optionA;
  final String optionB;
  final String optionC;
  final String optionD;

  const QuizQuestionModel({
    required this.id,
    required this.question,
    required this.optionA,
    required this.optionB,
    required this.optionC,
    required this.optionD,
  });

  factory QuizQuestionModel.fromJson(Map<String, dynamic> json) {
    return QuizQuestionModel(
      id: json['id'] as String,
      question: json['question'] as String,
      optionA: json['optionA'] as String? ?? json['option_a'] as String? ?? '',
      optionB: json['optionB'] as String? ?? json['option_b'] as String? ?? '',
      optionC: json['optionC'] as String? ?? json['option_c'] as String? ?? '',
      optionD: json['optionD'] as String? ?? json['option_d'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'question': question,
    'optionA': optionA,
    'optionB': optionB,
    'optionC': optionC,
    'optionD': optionD,
  };

  /// All options as a list for easy iteration
  List<MapEntry<String, String>> get options => [
    MapEntry('A', optionA),
    MapEntry('B', optionB),
    MapEntry('C', optionC),
    MapEntry('D', optionD),
  ];
}

/// Certificate earned after completing a course quiz
class CertificateModel {
  final String id;
  final String courseId;
  final String courseTitle;
  final int score;
  final bool passed;
  final DateTime earnedAt;

  const CertificateModel({
    required this.id,
    required this.courseId,
    required this.courseTitle,
    required this.score,
    required this.passed,
    required this.earnedAt,
  });

  factory CertificateModel.fromJson(Map<String, dynamic> json) {
    return CertificateModel(
      id: json['id'] as String,
      courseId: json['courseId'] as String? ?? json['course'] as String? ?? '',
      courseTitle: json['courseTitle'] as String? ?? '',
      score: json['score'] as int? ?? 0,
      passed: json['passed'] as bool? ?? false,
      earnedAt: json['earnedAt'] != null
          ? DateTime.parse(json['earnedAt'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'courseId': courseId,
    'courseTitle': courseTitle,
    'score': score,
    'passed': passed,
    'earnedAt': earnedAt.toIso8601String(),
  };
}
