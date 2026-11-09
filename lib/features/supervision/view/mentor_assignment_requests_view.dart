import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/service_locator.dart';
import '../../../core/neo/neo.dart';
import '../../../core/network/api_endpoints.dart';
import '../supervision_cache.dart';

class MentorAssignmentRequestsView extends ConsumerStatefulWidget {
  const MentorAssignmentRequestsView({super.key});

  @override
  ConsumerState<MentorAssignmentRequestsView> createState() =>
      _MentorAssignmentRequestsViewState();
}

class _MentorAssignmentRequestsViewState
    extends ConsumerState<MentorAssignmentRequestsView> {
  List<Map<String, dynamic>> _requests = const [];
  List<Map<String, dynamic>> _mentors = const [];
  final _selected = <String, String>{};
  bool _loading = true;
  String? _error;
  bool _offline = false;
  bool _assigning = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final responses = await Future.wait([
        loadSupervisionSnapshot(
          ref,
          '${ApiEndpoints.mentorAssignmentRequests}?status=PENDING',
        ),
        loadSupervisionSnapshot(
          ref,
          '${ApiEndpoints.onboardingMentorCandidates}?limit=50',
        ),
      ]);
      if (!mounted) return;
      setState(() {
        _offline = responses.any((value) => value['offline'] == true);
        _requests = (responses[0]['payload'] as List? ?? const [])
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();
        _mentors = (responses[1]['payload'] as List? ?? const [])
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();
      });
    } catch (_) {
      if (mounted) {
        setState(() => _error = context.tr('mentor_requests.load_failed'));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _assign(Map<String, dynamic> request) async {
    final id = '${request['id']}';
    final mentorId = _selected[id];
    if (mentorId == null || _offline || _assigning) return;
    setState(() => _assigning = true);
    try {
      await ref
          .read(apiClientProvider)
          .post(
            ApiEndpoints.assignMentorRequest(id),
            data: {'mentor_id': mentorId},
          );
      await _load();
    } on DioException catch (error) {
      if (!mounted) return;
      final body = error.response?.data;
      setState(
        () => _error = body is Map
            ? '${body['detail'] ?? error.message}'
            : error.message,
      );
    } finally {
      if (mounted) setState(() => _assigning = false);
    }
  }

  @override
  Widget build(BuildContext context) => NeoPageScaffold(
    title: context.tr('mentor_requests.title'),
    navIndex: 2,
    onRefresh: _load,
    children: [
      if (_offline) Text(context.tr('reports_missing.offline_snapshot')),
      Text(context.tr('mentor_requests.subtitle')),
      const SizedBox(height: 12),
      if (_loading) const NeoLoadingState(),
      if (_error != null) NeoErrorState(message: _error!, onRetry: _load),
      if (!_loading && _error == null && _requests.isEmpty)
        NeoEmptyState(
          icon: Icons.handshake_outlined,
          title: context.tr('mentor_requests.empty'),
          message: context.tr('mentor_requests.empty_hint'),
        ),
      for (final request in _requests) ...[
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${request['menteeName'] ?? request['mentee_name'] ?? ''}',
                style: const TextStyle(
                  fontFamily: 'Outfit',
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                context.tr(
                  'mentor_requests.location',
                  namedArgs: {'location': '${request['locality'] ?? '-'}'},
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _selected['${request['id']}'],
                decoration: InputDecoration(
                  labelText: context.tr('mentor_requests.select_mentor'),
                ),
                items: [
                  for (final mentor in _mentors)
                    DropdownMenuItem(
                      value:
                          '${mentor['mentorProfileId'] ?? mentor['mentor_profile_id']}',
                      child: Text(
                        '${mentor['displayName'] ?? mentor['display_name'] ?? mentor['firstName'] ?? ''} · ${mentor['menteeCount'] ?? mentor['mentee_count'] ?? 0}/5',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) => setState(() {
                  if (value != null) _selected['${request['id']}'] = value;
                }),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  icon: const Icon(Icons.handshake),
                  label: Text(context.tr('mentor_requests.assign')),
                  onPressed:
                      _offline ||
                          _assigning ||
                          _selected['${request['id']}'] == null
                      ? null
                      : () => _assign(request),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
      ],
    ],
  );
}
