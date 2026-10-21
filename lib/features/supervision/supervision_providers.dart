import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../admin/provider/admin_provider.dart';
import '../reporting/model/report_model.dart';

final sectorReportsProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, String?>(
      (ref, mentorId) => ref
          .watch(adminRepositoryProvider)
          .getSectorReports(mentorId: mentorId),
    );

final mentorMenteesProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>(
      (ref, mentorId) =>
          ref.watch(adminRepositoryProvider).getMentorMentees(mentorId),
    );

final mentorProgressProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, String>(
      (ref, mentorId) =>
          ref.watch(adminRepositoryProvider).getMentorProgress(mentorId),
    );

const reviewedStatuses = {'APPROVED', 'REJECTED'};

bool reportNeedsReview(Map<String, dynamic> row) =>
    !reviewedStatuses.contains('${row['status'] ?? ''}');

/// Rapport du tableau de bord (clés camelCase ou snake_case) vers [ReportModel].
ReportModel reportFromDashboard(Map<String, dynamic> raw) {
  final json = Map<String, dynamic>.from(raw);
  final sessions = json['sessions'] as List<dynamic>? ?? const [];
  json['id'] = '${json['id'] ?? ''}';
  json['sessions'] = [
    for (var i = 0; i < sessions.length; i++)
      if (sessions[i] is Map)
        {
          ...Map<String, dynamic>.from(sessions[i] as Map),
          'id': '${(sessions[i] as Map)['id'] ?? i}',
          'mentee':
              '${(sessions[i] as Map)['mentee'] ?? (sessions[i] as Map)['menteeId'] ?? (sessions[i] as Map)['mentee_id'] ?? ''}',
        },
  ];
  final week = json['weekStartDate'] ?? json['week_start_date'];
  json.remove('week_start_date');
  json['weekStartDate'] = week == null || '$week'.isEmpty ? null : '$week';
  json['mentorName'] ??= json['mentor_name'];
  json['mentorPhotoUrl'] ??=
      json['mentor_photo_url'] ?? json['author_photo_url'];
  json['reviewNotes'] ??= json['review_notes'];
  json['reviewerName'] ??= json['reviewer_name'];
  json['sessionModeLabel'] ??= json['session_mode_label'];
  json['sessionDurationLabel'] ??= json['session_duration_label'];
  return ReportModel.fromJson(json);
}
