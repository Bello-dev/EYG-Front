/// Quote of the Day Model
///
/// From GET /quote/today/
class QuoteModel {
  final String text;
  final String? author;

  const QuoteModel({
    required this.text,
    this.author,
  });

  factory QuoteModel.fromJson(Map<String, dynamic> json) {
    return QuoteModel(
      text: json['text'] as String? ?? json['quote'] as String? ?? '',
      author: json['author'] as String?,
    );
  }
}

/// Version check result
///
/// From POST /version/check/
class VersionCheckResult {
  final bool updateRequired;
  final String? latestVersion;
  final String? downloadUrl;
  final String? message;

  const VersionCheckResult({
    this.updateRequired = false,
    this.latestVersion,
    this.downloadUrl,
    this.message,
  });

  factory VersionCheckResult.fromJson(Map<String, dynamic> json) {
    return VersionCheckResult(
      updateRequired: json['updateRequired'] as bool? ?? false,
      latestVersion: json['latestVersion'] as String?,
      downloadUrl: json['downloadUrl'] as String?,
      message: json['message'] as String?,
    );
  }
}

/// Dashboard statistics (ADMIN_HQ+)
class DashboardStats {
  final int totalMentors;
  final int totalMentees;
  final int totalReports;
  final int pendingRisks;
  final int activeCourses;

  const DashboardStats({
    this.totalMentors = 0,
    this.totalMentees = 0,
    this.totalReports = 0,
    this.pendingRisks = 0,
    this.activeCourses = 0,
  });

  factory DashboardStats.fromJson(Map<String, dynamic> json) {
    return DashboardStats(
      totalMentors: json['totalMentors'] as int? ?? 0,
      totalMentees: json['totalMentees'] as int? ?? 0,
      totalReports: json['totalReports'] as int? ?? 0,
      pendingRisks: json['pendingRisks'] as int? ?? 0,
      activeCourses: json['activeCourses'] as int? ?? 0,
    );
  }
}
