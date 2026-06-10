/// Quote of the Day Model
///
/// From GET /quote/today/
class QuoteModel {

  const QuoteModel({
    required this.text,
    this.author,
  });

  factory QuoteModel.fromJson(Map<String, dynamic> json) => QuoteModel(
      text:
          json['text'] as String? ??
          json['text_content'] as String? ??
          json['quote'] as String? ??
          '',
      author: json['author'] as String?,
    );
  final String text;
  final String? author;
}

/// Version check result
///
/// From POST /version/check/
class VersionCheckResult {

  const VersionCheckResult({
    this.updateRequired = false,
    this.latestVersion,
    this.downloadUrl,
    this.message,
  });

  factory VersionCheckResult.fromJson(Map<String, dynamic> json) =>
      VersionCheckResult(
        updateRequired:
            json['updateRequired'] as bool? ??
            json['update_required'] as bool? ??
            false,
        latestVersion:
            json['latestVersion'] as String? ??
            json['latest_version'] as String?,
        downloadUrl:
            json['downloadUrl'] as String? ?? json['download_url'] as String?,
        message: json['message'] as String?,
      );
  final bool updateRequired;
  final String? latestVersion;
  final String? downloadUrl;
  final String? message;
}

/// Dashboard statistics (ADMIN_HQ+)
class DashboardStats {

  const DashboardStats({
    this.totalMentors = 0,
    this.totalMentees = 0,
    this.totalReports = 0,
    this.pendingRisks = 0,
    this.activeCourses = 0,
  });

  factory DashboardStats.fromJson(Map<String, dynamic> json) => DashboardStats(
      totalMentors: json['totalMentors'] as int? ?? 0,
      totalMentees: json['totalMentees'] as int? ?? 0,
      totalReports: json['totalReports'] as int? ?? 0,
      pendingRisks: json['pendingRisks'] as int? ?? 0,
      activeCourses: json['activeCourses'] as int? ?? 0,
    );
  final int totalMentors;
  final int totalMentees;
  final int totalReports;
  final int pendingRisks;
  final int activeCourses;
}
