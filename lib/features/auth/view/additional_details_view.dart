import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mentor_her/core/di/service_locator.dart';
import 'package:mentor_her/core/router/app_router.dart';
import 'package:mentor_her/features/auth/providers/profile_setup_provider.dart';

/// Additional Details View
///
/// Collects bio and optional mentor info, then calls
/// POST /auth/complete-profile/ to finalize signup.
class AdditionalDetailsView extends ConsumerStatefulWidget {
  const AdditionalDetailsView({super.key});

  @override
  ConsumerState<AdditionalDetailsView> createState() =>
      _AdditionalDetailsViewState();
}

class _AdditionalDetailsViewState
    extends ConsumerState<AdditionalDetailsView> {
  final TextEditingController _bioController = TextEditingController();
  final TextEditingController _needsController = TextEditingController();
  bool? _hasMentor;
  String? _selectedMentor;

  @override
  void initState() {
    super.initState();
    _bioController.addListener(() {
      ref.read(profileSetupProvider.notifier).setBio(
            _bioController.text.trim(),
          );
    });
  }

  /// Complete profile via the real backend
  Future<void> _submitProfile() async {
    final success =
        await ref.read(profileSetupProvider.notifier).completeSetup();

    if (!mounted) return;

    if (success) {
      // Mark auth as complete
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

  void _showMentorDetailsSheet(bool hasMentor) {
    setState(() {
      _hasMentor = hasMentor;
    });

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
            left: 24,
            right: 24,
            top: 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag Handle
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
                  tr('additional_details.mentor_name_hint'),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 16),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: tr('additional_details.mentor_name_hint'),
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: const Icon(Icons.keyboard_arrow_down),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                    ),
                    onChanged: (val) {
                      _selectedMentor = val;
                    },
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: Text(
                    "Request a new mentor if yours isn't listed",
                    style: TextStyle(
                      color: const Color(0xFF2CB5EA),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ] else ...[
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.lightBlue.shade50,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.person_search_outlined,
                        color: Color(0xFF2CB5EA),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      tr('additional_details.request_mentor_btn'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  tr('additional_details.request_mentor_info'),
                  style: const TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 24),
                Text(
                  tr('additional_details.needs_label'),
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.blueGrey,
                      ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _needsController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: tr('additional_details.needs_hint'),
                    hintStyle: TextStyle(
                      color: Colors.grey.shade400,
                      fontStyle: FontStyle.italic,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade50,
                    contentPadding: const EdgeInsets.all(16),
                  ),
                ),
              ],

              const SizedBox(height: 32),

              // Submit inside sheet — calls the real API
              SizedBox(
                width: double.infinity,
                child: Consumer(
                  builder: (context, ref, _) {
                    final isLoading =
                        ref.watch(profileSetupProvider).isLoading;
                    return ElevatedButton(
                      onPressed: isLoading
                          ? null
                          : () {
                              Navigator.pop(context); // Close sheet
                              _submitProfile(); // Call API
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2CB5EA),
                        foregroundColor: Colors.white,
                        padding:
                            const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(tr('additional_details.submit')),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(profileSetupProvider);

    return Scaffold(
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
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('additional_details.title'),
                style: Theme.of(context)
                    .textTheme
                    .headlineMedium
                    ?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                'Help us connect you with your community.',
                style: Theme.of(context)
                    .textTheme
                    .bodyLarge
                    ?.copyWith(color: Colors.blueGrey),
              ),

              const SizedBox(height: 32),

              // Bio Input (maps to backend "bio" field)
              Text(
                'BIO (OPTIONAL)',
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
                  hintText: 'Tell us a little about yourself...',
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

              // Do you have a mentor?
              Text(
                tr('additional_details.mentor_question'),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.blueGrey,
                    ),
              ),
              const SizedBox(height: 16),
              Row(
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

              const SizedBox(height: 32),

              // Error message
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
                      Icon(Icons.error_outline,
                          color: Colors.red.shade700, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          profileState.errorMessage!,
                          style:
                              TextStyle(color: Colors.red.shade700),
                        ),
                      ),
                    ],
                  ),
                ),

              // Direct submit button (without mentor bottom sheet)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: profileState.isLoading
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
      ),
    );
  }

  Widget _buildDot(bool isActive) {
    return Container(
      width: isActive ? 24 : 4,
      height: 4,
      decoration: BoxDecoration(
        color: isActive
            ? const Color(0xFF2CB5EA)
            : Colors.grey.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }

  Widget _buildOptionButton(String label, bool value) {
    final isSelected = _hasMentor == value;
    return InkWell(
      onTap: () => _showMentorDetailsSheet(value),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF2CB5EA)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF2CB5EA)
                : Colors.grey.shade300,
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
    _needsController.dispose();
    super.dispose();
  }
}
