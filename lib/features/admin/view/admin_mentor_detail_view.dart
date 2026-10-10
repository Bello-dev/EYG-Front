import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../reporting/widgets/flag_risk_dialog.dart';
import '../provider/admin_provider.dart';
import '../widgets/admin_back_button.dart';

class AdminMentorDetailView extends ConsumerWidget {
  const AdminMentorDetailView({super.key, required this.mentorId});

  final String mentorId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(adminMentorDetailProvider(mentorId));
    final mentees = ref.watch(_mentorMenteesProvider(mentorId));
    final progress = ref.watch(_mentorProgressProvider(mentorId));
    final reports = ref.watch(_mentorReportsProvider(mentorId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(tr('admin.mentor_detail_title')),
        backgroundColor: AppColors.background,
        leading: const AdminBackButton(),
      ),
      body: detail.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('$error')),
        data: (mentor) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(mentor.name, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(mentor.phone ?? mentor.email),
            const SizedBox(height: 8),
            Text(
              mentor.isCertified
                  ? tr('admin.mentor_certified')
                  : tr('admin.mentor_not_certified'),
            ),
            const SizedBox(height: 20),
            Text(
              tr('admin.mentor_progress_title'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            progress.when(
              loading: () => const LinearProgressIndicator(),
              error: (error, _) => Text('$error'),
              data: (payload) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final raw
                      in (payload['courses'] as List<dynamic>? ?? const []))
                    Builder(
                      builder: (context) {
                        final course = Map<String, dynamic>.from(raw as Map);
                        final percent =
                            course['progressPercent'] ??
                            course['progress_percent'] ??
                            0;
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text('${course['title'] ?? ''}'),
                          subtitle: Text(
                            '${course['completedModules'] ?? course['completed_modules'] ?? 0}'
                            '/${course['totalModules'] ?? course['total_modules'] ?? 0}'
                            ' · $percent%',
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              tr('admin.mentor_mentees_title'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            mentees.when(
              loading: () => const LinearProgressIndicator(),
              error: (error, _) => Text('$error'),
              data: (rows) => Column(
                children: [
                  for (final row in rows)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('${row['name'] ?? ''}'),
                      subtitle: Text(
                        '${row['schoolName'] ?? row['school_name'] ?? ''} · ${row['schoolStatus'] ?? row['school_status'] ?? ''}',
                      ),
                      trailing: IconButton(
                        tooltip: tr('admin.flag_risk'),
                        icon: const Icon(Icons.flag_outlined),
                        onPressed: () async {
                          final menteeId = '${row['id'] ?? ''}';
                          if (menteeId.isEmpty) return;
                          final saved = await showFlagRiskDialog(
                            context: context,
                            ref: ref,
                            menteeId: menteeId,
                            menteeName: '${row['name'] ?? ''}',
                          );
                          if (saved && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(tr('admin.flag_risk_success')),
                              ),
                            );
                          }
                        },
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              tr('admin.mentor_reports_title'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            reports.when(
              loading: () => const LinearProgressIndicator(),
              error: (error, _) => Text('$error'),
              data: (rows) => Column(
                children: [
                  for (final row in rows)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        '${row['weekStartDate'] ?? row['week_start_date'] ?? ''}',
                      ),
                      subtitle: Text('${row['status'] ?? ''}'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/admin/reports/${row['id']}'),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final _mentorMenteesProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>((ref, mentorId) {
      return ref.watch(adminRepositoryProvider).getMentorMentees(mentorId);
    });

final _mentorProgressProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, String>((ref, mentorId) {
      return ref.watch(adminRepositoryProvider).getMentorProgress(mentorId);
    });

final _mentorReportsProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>((ref, mentorId) {
      return ref
          .watch(adminRepositoryProvider)
          .getSectorReports(mentorId: mentorId);
    });
