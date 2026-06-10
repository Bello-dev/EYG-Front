import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mentor_her/core/di/current_user_provider.dart';
import 'package:mentor_her/core/di/service_locator.dart';
import 'package:mentor_her/core/layout/responsive.dart';
import 'package:mentor_her/core/router/app_router.dart';
import 'package:mentor_her/core/widgets/auth_page_shell.dart';
import 'package:mentor_her/features/auth/providers/profile_setup_provider.dart';
import 'package:mentor_her/features/mentorship/model/mentor_status_model.dart';

/// Additional Details View
///
/// Collects bio and mentor assignment (manual or auto), then calls
/// POST /auth/complete-profile/ to finalize signup.
class AdditionalDetailsView extends ConsumerStatefulWidget {
  const AdditionalDetailsView({super.key});

  @override
  ConsumerState<AdditionalDetailsView> createState() =>
      _AdditionalDetailsViewState();
}

class _AdditionalDetailsViewState extends ConsumerState<AdditionalDetailsView> {
  final TextEditingController _bioController = TextEditingController();
  final TextEditingController _localityController = TextEditingController();
  final TextEditingController _mentorSearchController = TextEditingController();
  bool? _hasMentor;
  String _mentorSearchQuery = '';
  List<MentorCandidateModel> _mentorCandidates = [];
  bool _loadingCandidates = false;
  String? _selectedMentorId;
  String? _selectedMentorName;

  @override
  void initState() {
    super.initState();
    _bioController.addListener(() {
      ref
          .read(profileSetupProvider.notifier)
          .setBio(_bioController.text.trim());
    });
    _localityController.addListener(() {
      ref
          .read(profileSetupProvider.notifier)
          .setLocality(_localityController.text.trim());
    });
  }

  Future<void> _loadMentorCandidates({String? query}) async {
    setState(() => _loadingCandidates = true);
    try {
      final repo = ref.read(mentorRepositoryProvider);
      final locality = _localityController.text.trim();
      final candidates = await repo.getOnboardingMentorCandidates(
        query: query,
        locality: locality.isNotEmpty ? locality : null,
      );
      if (mounted) {
        setState(() {
          _mentorCandidates = candidates;
          _loadingCandidates = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _loadingCandidates = false);
      }
    }
  }

  Future<void> _submitProfile() async {
    final profileState = ref.read(profileSetupProvider);
    if (!profileState.isMentorSelectionComplete) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('additional_details.mentor_selection_required')),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final success = await ref
        .read(profileSetupProvider.notifier)
        .completeSetup();

    if (!mounted) return;

    if (success) {
      ref.invalidate(currentUserProvider);
      ref.read(authStateProvider.notifier).setAuthenticated();
      context.go(RoutePaths.home);
    } else {
      final error = ref.read(profileSetupProvider).errorMessage;
      if (error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _applyMentorSelection(bool hasMentor) {
    setState(() => _hasMentor = hasMentor);
    if (hasMentor) {
      if (_selectedMentorId != null && _selectedMentorId!.isNotEmpty) {
        ref
            .read(profileSetupProvider.notifier)
            .setManualMentor(_selectedMentorId!);
      }
    } else {
      ref.read(profileSetupProvider.notifier).setAutoMentorAssignment(
        _localityController.text.trim(),
      );
    }
  }

  void _showMentorDetailsSheet(bool hasMentor) {
    _applyMentorSelection(hasMentor);
    if (hasMentor) {
      _loadMentorCandidates();
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
          left: 24,
          right: 24,
          top: 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 24),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            if (hasMentor) ...[
              Text(
                tr('additional_details.mentor_name_label'),
                style: Theme.of(sheetContext).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _mentorSearchController,
                decoration: InputDecoration(
                  hintText: tr('additional_details.mentor_name_hint'),
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                ),
                onChanged: (value) {
                  _mentorSearchQuery = value.trim();
                  _loadMentorCandidates(query: _mentorSearchQuery);
                },
              ),
              const SizedBox(height: 12),
              if (_loadingCandidates)
                const Center(child: CircularProgressIndicator())
              else if (_mentorCandidates.isEmpty)
                Text(
                  tr('additional_details.no_mentors_found'),
                  style: TextStyle(color: Colors.grey.shade600),
                )
              else
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(sheetContext).size.height * 0.35,
                  ),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _mentorCandidates.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final candidate = _mentorCandidates[index];
                      final isSelected =
                          _selectedMentorId == candidate.mentorProfileId;
                      return ListTile(
                        title: Text(candidate.displayName),
                        subtitle: candidate.villageName != null
                            ? Text(candidate.villageName!)
                            : null,
                        trailing: isSelected
                            ? const Icon(Icons.check_circle, color: Color(0xFF2CB5EA))
                            : null,
                        onTap: () {
                          setState(() {
                            _selectedMentorId = candidate.mentorProfileId;
                            _selectedMentorName = candidate.displayName;
                          });
                          ref
                              .read(profileSetupProvider.notifier)
                              .setManualMentor(candidate.mentorProfileId);
                        },
                      );
                    },
                  ),
                ),
            ] else ...[
              Text(
                tr('additional_details.request_mentor_title'),
                style: Theme.of(sheetContext).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                tr('additional_details.request_mentor_info'),
                style: const TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 20),
              Text(
                tr('additional_details.locality_label'),
                style: Theme.of(sheetContext).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.blueGrey,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _localityController,
                decoration: InputDecoration(
                  hintText: tr('profile_setup.location_hint'),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                ),
                onChanged: (_) {
                  ref
                      .read(profileSetupProvider.notifier)
                      .setAutoMentorAssignment(_localityController.text.trim());
                },
              ),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  _applyMentorSelection(hasMentor);
                  Navigator.pop(sheetContext);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2CB5EA),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(tr('common.confirm')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(profileSetupProvider);
    final canSubmit = profileState.isMentorSelectionComplete;

    return AuthPageShell(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Row(
              children: [
                _buildDot(false),
                const SizedBox(width: 4),
                _buildDot(false),
                const SizedBox(width: 4),
                _buildDot(true),
              ],
            ),
          ),
        ],
        elevation: 0,
        backgroundColor: Colors.transparent,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: ResponsiveScrollPage(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              tr('additional_details.title'),
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              tr('additional_details.subtitle'),
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: Colors.blueGrey),
            ),
            const SizedBox(height: 32),
            Text(
              tr('additional_details.bio_label'),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.blueGrey,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _bioController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: tr('additional_details.bio_hint'),
                prefixIcon: const Padding(
                  padding: EdgeInsets.only(bottom: 48),
                  child: Icon(Icons.edit_note_outlined),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.grey.shade50,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
              ),
            ),
            const SizedBox(height: 32),
            Text(
              tr('additional_details.mentor_question'),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.blueGrey,
              ),
            ),
            const SizedBox(height: 16),
            if (context.isCompactWidth) Column(
                    children: [
                      _buildOptionButton(tr('additional_details.yes'), true),
                      const SizedBox(height: 12),
                      _buildOptionButton(tr('additional_details.no'), false),
                    ],
                  ) else Row(
                    children: [
                      Expanded(
                        child: _buildOptionButton(
                          tr('additional_details.yes'),
                          true,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildOptionButton(
                          tr('additional_details.no'),
                          false,
                        ),
                      ),
                    ],
                  ),
            if (_hasMentor == true && _selectedMentorName != null) ...[
              const SizedBox(height: 12),
              Text(
                tr(
                  'additional_details.selected_mentor',
                  namedArgs: {'name': _selectedMentorName!},
                ),
                style: TextStyle(
                  color: Colors.green.shade700,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (_hasMentor == false &&
                _localityController.text.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                tr(
                  'additional_details.auto_assignment_locality',
                  namedArgs: {'locality': _localityController.text.trim()},
                ),
                style: TextStyle(
                  color: Colors.green.shade700,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 32),
            if (profileState.errorMessage != null)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.error_outline,
                      color: Colors.red.shade700,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        profileState.errorMessage!,
                        style: TextStyle(color: Colors.red.shade700),
                      ),
                    ),
                  ],
                ),
              ),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: profileState.isLoading || !canSubmit
                    ? null
                    : _submitProfile,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2CB5EA),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                child: profileState.isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(tr('additional_details.submit')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDot(bool isActive) => Container(
    width: isActive ? 24 : 4,
    height: 4,
    decoration: BoxDecoration(
      color: isActive
          ? const Color(0xFF2CB5EA)
          : Colors.grey.withValues(alpha: 0.3),
      borderRadius: BorderRadius.circular(2),
    ),
  );

  Widget _buildOptionButton(String label, bool value) {
    final isSelected = _hasMentor == value;
    return InkWell(
      onTap: () => _showMentorDetailsSheet(value),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF2CB5EA) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? const Color(0xFF2CB5EA) : Colors.grey.shade300,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _bioController.dispose();
    _localityController.dispose();
    _mentorSearchController.dispose();
    super.dispose();
  }
}
