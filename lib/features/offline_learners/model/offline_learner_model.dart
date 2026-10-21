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
        sectionId: (json['section_id'] ?? json['sectionId'])?.toString(),
        sectionTitle: (json['section_title'] ?? json['sectionTitle'] ?? '')
            .toString(),
        orderIndex:
            json['order_index'] as int? ?? json['orderIndex'] as int? ?? 0,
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
    this.photoUrl = '',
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
    Object? pick(List<String> keys) {
      for (final key in keys) {
        if (json.containsKey(key) && json[key] != null) return json[key];
      }
      return null;
    }

    int asInt(Object? value) {
      if (value is int) return value;
      return int.tryParse(value?.toString() ?? '') ?? 0;
    }

    bool asBool(Object? value) {
      if (value is bool) return value;
      final text = value?.toString().toLowerCase();
      return text == 'true' || text == '1';
    }

    final modules =
        (pick(['incomplete_modules', 'incompleteModules']) as List<dynamic>? ??
                const [])
            .whereType<Map>()
            .map(
              (e) =>
                  OfflineLearnerModule.fromJson(Map<String, dynamic>.from(e)),
            )
            .toList();

    return OfflineLearnerModel(
      id: pick(['id'])?.toString() ?? '',
      firstName: (pick(['first_name', 'firstName']) ?? '').toString(),
      lastName: (pick(['last_name', 'lastName']) ?? '').toString(),
      displayName: (pick(['display_name', 'displayName']) ?? '').toString(),
      photoUrl: (pick(['photo_url', 'photoUrl']) ?? '').toString(),
      role: (pick(['role']) ?? 'MENTEE').toString(),
      managedById: pick(['managed_by_id', 'managedById'])?.toString(),
      managedByName: (pick(['managed_by_name', 'managedByName']) ?? '')
          .toString(),
      courseId: pick(['course_id', 'courseId'])?.toString(),
      courseTitle: (pick(['course_title', 'courseTitle']) ?? '').toString(),
      progressPercent: asInt(pick(['progress_percent', 'progressPercent'])),
      completedModules: asInt(pick(['completed_modules', 'completedModules'])),
      totalModules: asInt(pick(['total_modules', 'totalModules'])),
      finalQuizPassed: asBool(pick(['final_quiz_passed', 'finalQuizPassed'])),
      finalQuizUnlocked: asBool(
        pick(['final_quiz_unlocked', 'finalQuizUnlocked']),
      ),
      minGlobalProgress: asInt(
        pick(['min_global_progress', 'minGlobalProgress']),
      ),
      hasCertificate: asBool(pick(['has_certificate', 'hasCertificate'])),
      certificateId: pick(['certificate_id', 'certificateId'])?.toString(),
      certificateUrl: (pick(['certificate_url', 'certificateUrl']) ?? '')
          .toString(),
      incompleteModules: modules,
    );
  }

  final String id;
  final String firstName;
  final String lastName;
  final String displayName;
  final String photoUrl;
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
