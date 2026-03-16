/// Course Model
///
/// Matches the Django backend `/training/courses/` response.
/// A course contains modules, which contain lessons and quiz questions.
class CourseModel {
  /// UUID
  final String id;

  /// Course title
  final String title;

  /// Course description
  final String? description;

  /// Cover image URL
  final String? coverImage;

  /// Whether the course is published
  final bool isPublished;

  /// Ordered list of modules
  final List<ModuleModel> modules;

  /// Course completion percentage (0-100)
  final int? completionPercent;

  /// Whether the user has completed this course
  final bool? isCompleted;

  /// When the course was created
  final DateTime createdAt;

  const CourseModel({
    required this.id,
    required this.title,
    this.description,
    this.coverImage,
    this.isPublished = true,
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
      coverImage: json['coverImage'] as String?,
      isPublished: json['isPublished'] as bool? ?? true,
      modules: (json['modules'] as List<dynamic>?)
              ?.map((e) => ModuleModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      completionPercent: json['completionPercent'] as int?,
      isCompleted: json['isCompleted'] as bool?,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'coverImage': coverImage,
        'isPublished': isPublished,
        'modules': modules.map((m) => m.toJson()).toList(),
        'completionPercent': completionPercent,
        'isCompleted': isCompleted,
        'createdAt': createdAt.toIso8601String(),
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
      lessons: (json['lessons'] as List<dynamic>?)
              ?.map((e) => LessonModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      quizQuestions: (json['quizQuestions'] as List<dynamic>?)
              ?.map(
                  (e) => QuizQuestionModel.fromJson(e as Map<String, dynamic>))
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
      courseId: json['courseId'] as String? ??
          json['course'] as String? ??
          '',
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
