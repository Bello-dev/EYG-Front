/// Certification Progress Model
///
/// Represents the user's progress in a certification course.
/// Backend-ready with JSON serialization.
class CertificationProgress {
  const CertificationProgress({
    required this.id,
    required this.title,
    required this.imageUrl,
    required this.badgeText,
    required this.progressPercentage,
    required this.currentModule,
    required this.totalModules,
    required this.minutesRemaining,
    required this.moduleId,
  });

  /// Create from JSON (for API responses)
  factory CertificationProgress.fromJson(Map<String, dynamic> json) =>
      CertificationProgress(
        id: json['id'] as String,
        title: json['title'] as String,
        imageUrl: json['image_url'] as String,
        badgeText: json['badge_text'] as String,
        progressPercentage: json['progress_percentage'] as int,
        currentModule: json['current_module'] as int,
        totalModules: json['total_modules'] as int,
        minutesRemaining: json['minutes_remaining'] as int,
        moduleId: json['module_id'] as String,
      );
  final String id;
  final String title;
  final String imageUrl;
  final String badgeText;
  final int progressPercentage;
  final int currentModule;
  final int totalModules;
  final int minutesRemaining;
  final String moduleId;

  /// Convert to JSON (for API requests)
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'image_url': imageUrl,
    'badge_text': badgeText,
    'progress_percentage': progressPercentage,
    'current_module': currentModule,
    'total_modules': totalModules,
    'minutes_remaining': minutesRemaining,
    'module_id': moduleId,
  };
}
