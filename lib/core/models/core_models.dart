/// Quote of the Day Model
///
/// From GET /quote/today/
class QuoteModel {
  const QuoteModel({
    this.id,
    required this.text,
    this.textEn,
    this.textFr,
    this.author,
    this.startsAt,
    this.expiresAt,
    this.isActive = true,
    this.isDefault = false,
  });

  factory QuoteModel.fromJson(Map<String, dynamic> json) => QuoteModel(
    id: json['id'] as String?,
    text:
        json['text'] as String? ??
        json['text_content'] as String? ??
        json['textContent'] as String? ??
        json['quote'] as String? ??
        '',
    textEn:
        json['text_content_en'] as String? ?? json['textContentEn'] as String?,
    textFr:
        json['text_content_fr'] as String? ?? json['textContentFr'] as String?,
    author: json['author'] as String?,
    startsAt: DateTime.tryParse(
      (json['starts_at'] ?? json['startsAt'] ?? '').toString(),
    ),
    expiresAt: DateTime.tryParse(
      (json['expires_at'] ?? json['expiresAt'] ?? '').toString(),
    ),
    isActive: json['is_active'] as bool? ?? json['isActive'] as bool? ?? true,
    isDefault:
        json['is_default'] as bool? ?? json['isDefault'] as bool? ?? false,
  );
  final String? id;
  final String text;
  final String? textEn;
  final String? textFr;
  final String? author;
  final DateTime? startsAt;
  final DateTime? expiresAt;
  final bool isActive;
  final bool isDefault;

  String displayText(String languageCode) {
    if (languageCode == 'fr') {
      final french = textFr?.trim();
      if (french != null && french.isNotEmpty) return french;
    } else {
      final english = textEn?.trim();
      if (english != null && english.isNotEmpty) return english;
    }
    return text.trim();
  }
}

class DailyQuotesPayload {
  const DailyQuotesPayload({
    required this.quotes,
    this.rotationIntervalSeconds = 10,
    this.source = 'admin',
  });

  factory DailyQuotesPayload.fromJson(Map<String, dynamic> json) {
    final rawQuotes = json['quotes'];
    final quotes = rawQuotes is List
        ? rawQuotes
              .whereType<Map<String, dynamic>>()
              .map(QuoteModel.fromJson)
              .where((quote) => quote.text.trim().isNotEmpty)
              .toList()
        : [
            QuoteModel.fromJson(json),
          ].where((quote) => quote.text.trim().isNotEmpty).toList();

    return DailyQuotesPayload(
      quotes: quotes,
      rotationIntervalSeconds:
          json['rotation_interval_seconds'] as int? ??
          json['rotationIntervalSeconds'] as int? ??
          10,
      source: json['source'] as String? ?? 'admin',
    );
  }

  final List<QuoteModel> quotes;
  final int rotationIntervalSeconds;
  final String source;
}

/// Version check result
///
/// From POST /version/check/
class VersionCheckResult {
  const VersionCheckResult({
    this.updateAvailable = false,
    this.updateRequired = false,
    this.isMandatory = false,
    this.latestVersion,
    this.downloadUrl,
    this.message,
  });

  factory VersionCheckResult.fromJson(Map<String, dynamic> json) {
    final rawLatest = json['latestVersion'] ?? json['latest_version'];
    final latest = rawLatest is Map
        ? Map<String, dynamic>.from(rawLatest)
        : null;
    final updateRequired =
        json['updateRequired'] as bool? ??
        json['update_required'] as bool? ??
        latest?['is_mandatory'] as bool? ??
        latest?['isMandatory'] as bool? ??
        false;

    return VersionCheckResult(
      updateAvailable:
          json['updateAvailable'] as bool? ??
          json['update_available'] as bool? ??
          updateRequired || latest != null,
      updateRequired: updateRequired,
      isMandatory:
          json['isMandatory'] as bool? ??
          json['is_mandatory'] as bool? ??
          updateRequired,
      latestVersion: rawLatest is String
          ? rawLatest
          : latest?['version_code'] as String? ??
                latest?['versionCode'] as String?,
      downloadUrl:
          json['downloadUrl'] as String? ?? json['download_url'] as String?,
      message: json['message'] as String?,
    );
  }

  final bool updateAvailable;
  final bool updateRequired;
  final bool isMandatory;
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
