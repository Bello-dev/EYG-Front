class OfflineLearnerModule {
  const OfflineLearnerModule({
    required this.id,
    required this.title,
    this.sectionId,
    this.sectionTitle = '',
    this.orderIndex = 0,
  });

  factory OfflineLearnerModule.fromJson(Map<String, dynamic> json) =>
      OfflineLearnerModule(
        id: json['id']?.toString() ?? '',
        title: (json['title'] ?? '').toString(),
        sectionId: json['section_id']?.toString(),
        sectionTitle: (json['section_title'] ?? '').toString(),
        orderIndex: json['order_index'] as int? ?? 0,
      );

  final String id;
  final String title;
  final String? sectionId;
  final String sectionTitle;
  final int orderIndex;
}

class OfflineLearnerModel {
  const OfflineLearnerModel({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.displayName,
    required this.role,
    this.managedById,
    this.managedByName = '',
    this.courseId,
    this.courseTitle = '',
    this.progressPercent = 0,
    this.completedModules = 0,
    this.totalModules = 0,
    this.finalQuizPassed = false,
    this.finalQuizUnlocked = false,
    this.minGlobalProgress = 0,
    this.hasCertificate = false,
    this.certificateId,
    this.certificateUrl = '',
    this.incompleteModules = const [],
  });

  factory OfflineLearnerModel.fromJson(Map<String, dynamic> json) {
    final modules = (json['incomplete_modules'] as List<dynamic>? ?? [])
        .whereType<Map>()
        .map((e) => OfflineLearnerModule.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    return OfflineLearnerModel(
      id: json['id']?.toString() ?? '',
      firstName: (json['first_name'] ?? '').toString(),
      lastName: (json['last_name'] ?? '').toString(),
      displayName: (json['display_name'] ?? '').toString(),
      role: (json['role'] ?? 'MENTEE').toString(),
      managedById: json['managed_by_id']?.toString(),
      managedByName: (json['managed_by_name'] ?? '').toString(),
      courseId: json['course_id']?.toString(),
      courseTitle: (json['course_title'] ?? '').toString(),
      progressPercent: json['progress_percent'] as int? ?? 0,
      completedModules: json['completed_modules'] as int? ?? 0,
      totalModules: json['total_modules'] as int? ?? 0,
      finalQuizPassed: json['final_quiz_passed'] as bool? ?? false,
      finalQuizUnlocked: json['final_quiz_unlocked'] as bool? ?? false,
      minGlobalProgress: json['min_global_progress'] as int? ?? 0,
      hasCertificate: json['has_certificate'] as bool? ?? false,
      certificateId: json['certificate_id']?.toString(),
      certificateUrl: (json['certificate_url'] ?? '').toString(),
      incompleteModules: modules,
    );
  }

  final String id;
  final String firstName;
  final String lastName;
  final String displayName;
  final String role;
  final String? managedById;
  final String managedByName;
  final String? courseId;
  final String courseTitle;
  final int progressPercent;
  final int completedModules;
  final int totalModules;
  final bool finalQuizPassed;
  final bool finalQuizUnlocked;
  final int minGlobalProgress;
  final bool hasCertificate;
  final String? certificateId;
  final String certificateUrl;
  final List<OfflineLearnerModule> incompleteModules;

  String get fullName {
    final name = '$firstName $lastName'.trim();
    if (name.isNotEmpty) return name;
    return displayName.isNotEmpty ? displayName : id;
  }
}
