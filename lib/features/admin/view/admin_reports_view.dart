import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/layout/responsive.dart';
import '../../../core/theme/app_colors.dart';
import '../../reporting/widgets/report_review_layout.dart';
import '../provider/admin_provider.dart';
import '../widgets/admin_back_button.dart';

class AdminReportsView extends ConsumerStatefulWidget {
  const AdminReportsView({super.key, this.mentorId});

  final String? mentorId;

  @override
  ConsumerState<AdminReportsView> createState() => _AdminReportsViewState();
}

class _AdminReportsViewState extends ConsumerState<AdminReportsView> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reports = ref.watch(_sectorReportsProvider(widget.mentorId));
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          tr('admin.reports_title'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        backgroundColor: AppColors.background,
        leading: const AdminBackButton(),
      ),
      body: reports.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('$error')),
        data: (rows) {
          final normalized = _query.toLowerCase();
          final visible = rows.where((row) {
            if (normalized.isEmpty) return true;
            final name = '${row['mentorName'] ?? row['mentor_name'] ?? ''}'
                .toLowerCase();
            final status = '${row['status'] ?? ''}'.toLowerCase();
            final week =
                '${row['weekStartDate'] ?? row['week_start_date'] ?? ''}'
                    .toLowerCase();
            return name.contains(normalized) ||
                status.contains(normalized) ||
                week.contains(normalized);
          }).toList();
          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: context.pageMaxWidth),
              child: Column(
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      context.pageHorizontalPadding,
                      16,
                      context.pageHorizontalPadding,
                      0,
                    ),
                    child: TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search),
                        hintText: tr('admin.reports_search_hint'),
                        filled: true,
                        fillColor: AppColors.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onChanged: (value) =>
                          setState(() => _query = value.trim()),
                    ),
                  ),
                  Expanded(
                    child: visible.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                tr('admin.report_empty'),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: EdgeInsets.fromLTRB(
                              context.pageHorizontalPadding,
                              16,
                              context.pageHorizontalPadding,
                              24 + context.viewPadding.bottom,
                            ),
                            itemCount: visible.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final row = visible[index];
                              final id = '${row['id'] ?? ''}';
                              final name =
                                  '${row['mentorName'] ?? row['mentor_name'] ?? ''}';
                              final status = '${row['status'] ?? ''}';
                              final week =
                                  '${row['weekStartDate'] ?? row['week_start_date'] ?? ''}';
                              return Material(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(16),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(16),
                                  onTap: () =>
                                      context.push('/admin/reports/$id'),
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                name,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  height: 1.3,
                                                ),
                                              ),
                                              const SizedBox(height: 8),
                                              Wrap(
                                                spacing: 8,
                                                runSpacing: 6,
                                                crossAxisAlignment:
                                                    WrapCrossAlignment.center,
                                                children: [
                                                  if (week.isNotEmpty)
                                                    Text(
                                                      week,
                                                      style: const TextStyle(
                                                        color: AppColors
                                                            .textSecondary,
                                                      ),
                                                    ),
                                                  ReportStatusChip(
                                                    label: reportStatusLabel(
                                                      status,
                                                    ),
                                                    status: status,
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        const Icon(Icons.chevron_right),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

final _sectorReportsProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, String?>(
      (ref, mentorId) => ref
          .watch(adminRepositoryProvider)
          .getSectorReports(mentorId: mentorId),
    );
