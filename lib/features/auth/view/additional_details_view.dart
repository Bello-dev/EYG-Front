import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:intl_phone_field/countries.dart';
import 'package:omundu/core/di/current_user_provider.dart';
import 'package:omundu/core/di/service_locator.dart';
import 'package:omundu/core/layout/responsive.dart';
import 'package:omundu/core/router/app_router.dart';
import 'package:omundu/core/theme/app_colors.dart';
import 'package:omundu/core/widgets/auth_page_shell.dart';
import 'package:omundu/core/widgets/profile_avatar.dart';
import 'package:omundu/features/auth/providers/otp_provider.dart';
import 'package:omundu/features/auth/providers/profile_setup_provider.dart';
import 'package:omundu/features/auth/widgets/country_selector_bottom_sheet.dart';
import 'package:omundu/features/mentorship/model/mentor_status_model.dart';
import '../../../core/neo/neo_shapes.dart';

/// Additional Details View
///
/// Collects location for every role, plus mentor assignment for mentees,
/// then calls POST /auth/complete-profile/ to finalize signup.
class AdditionalDetailsView extends ConsumerStatefulWidget {
  const AdditionalDetailsView({super.key});

  @override
  ConsumerState<AdditionalDetailsView> createState() =>
      _AdditionalDetailsViewState();
}

class _AdditionalDetailsViewState extends ConsumerState<AdditionalDetailsView> {
  final TextEditingController _bioController = TextEditingController();
  final TextEditingController _localityController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _ageController = TextEditingController();
  final TextEditingController _mentorSearchController = TextEditingController();
  Country? _selectedCountry;
  bool _profileLocationInitialized = false;
  bool? _hasMentor;
  bool _assignmentRequested = false;
  String _mentorSearchQuery = '';
  bool _loadingLocation = false;
  String? _locationMessageKey;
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
    _cityController.addListener(() {
      ref
          .read(profileSetupProvider.notifier)
          .setCity(_cityController.text.trim());
    });
    _ageController.addListener(() {
      ref
          .read(profileSetupProvider.notifier)
          .setEstimatedAge(int.tryParse(_ageController.text.trim()));
    });
  }

  @override
  void dispose() {
    _bioController.dispose();
    _localityController.dispose();
    _cityController.dispose();
    _ageController.dispose();
    _mentorSearchController.dispose();
    super.dispose();
  }

  Country? _countryByCode(String code) {
    final normalized = code.trim().toUpperCase();
    for (final country in countries) {
      if (country.code.toUpperCase() == normalized) return country;
    }
    return null;
  }

  void _initializeProfileLocation({
    required String countryCode,
    required String city,
  }) {
    if (_profileLocationInitialized) return;
    _profileLocationInitialized = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final profileState = ref.read(profileSetupProvider);
      final initialCountryCode = profileState.countryCode.isNotEmpty
          ? profileState.countryCode
          : countryCode;
      final initialCity = profileState.city.isNotEmpty
          ? profileState.city
          : city;
      setState(() {
        _selectedCountry = _countryByCode(initialCountryCode);
        if (_cityController.text.isEmpty && initialCity.isNotEmpty) {
          _cityController.text = initialCity;
        }
      });
      if (initialCountryCode.isNotEmpty) {
        ref
            .read(profileSetupProvider.notifier)
            .setCountryCode(initialCountryCode);
      }
    });
  }

  Future<void> _selectOperatingCountry() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => CountrySelectorBottomSheet(
        selectedCountry: _selectedCountry,
        showDialCode: false,
        onCountrySelected: (country) {
          final changed = _selectedCountry?.code != country.code;
          setState(() => _selectedCountry = country);
          ref.read(profileSetupProvider.notifier).setCountryCode(country.code);
          if (changed) _cityController.clear();
        },
      ),
    );
  }

  Future<void> _useCurrentLocation() async {
    setState(() {
      _loadingLocation = true;
      _locationMessageKey = null;
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          _locationMessageKey = 'additional_details.location_service_disabled';
          _loadingLocation = false;
        });
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        setState(() {
          _locationMessageKey = 'additional_details.location_permission_denied';
          _loadingLocation = false;
        });
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 12),
        ),
      );

      ref
          .read(profileSetupProvider.notifier)
          .setCoordinates(
            latitude: position.latitude,
            longitude: position.longitude,
          );
      if (_hasMentor == false && !_assignmentRequested) {
        ref
            .read(profileSetupProvider.notifier)
            .setAutoMentorAssignment(_localityController.text.trim());
      }
      if (!mounted) return;
      setState(() {
        _locationMessageKey = 'additional_details.location_enabled';
        _loadingLocation = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _locationMessageKey = 'additional_details.location_unavailable';
        _loadingLocation = false;
      });
    }
  }

  Future<void> _submitProfile({required bool requiresMentorSelection}) async {
    final profileState = ref.read(profileSetupProvider);
    final isComplete =
        profileState.isLocationComplete &&
        (!requiresMentorSelection || profileState.isMentorSelectionComplete);
    if (!isComplete) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              !profileState.isLocationComplete
                  ? 'additional_details.profile_location_required'
                  : 'additional_details.mentor_selection_required',
            ),
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final success = await ref
        .read(profileSetupProvider.notifier)
        .completeSetup(requiresMentorSelection: requiresMentorSelection);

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
    setState(() {
      _hasMentor = hasMentor;
      _assignmentRequested = false;
    });
    if (hasMentor) {
      ref
          .read(profileSetupProvider.notifier)
          .setManualMentor(_selectedMentorId ?? '');
    } else {
      ref
          .read(profileSetupProvider.notifier)
          .setAutoMentorAssignment(_localityController.text.trim());
    }
  }

  void _requestMentorAssignment(BuildContext sheetContext) {
    setState(() {
      _hasMentor = false;
      _assignmentRequested = true;
      _selectedMentorId = null;
      _selectedMentorName = null;
    });
    ref
        .read(profileSetupProvider.notifier)
        .requestMentorAssignment(locality: _localityController.text.trim());
    Navigator.pop(sheetContext);
  }

  void _continueWithoutMentor() {
    setState(() {
      _hasMentor = null;
      _assignmentRequested = false;
      _selectedMentorId = null;
      _selectedMentorName = null;
    });
    ref.read(profileSetupProvider.notifier).continueWithoutMentor();
  }

  Future<List<MentorCandidateModel>> _fetchMentorCandidates({
    String? query,
    bool includeLocationFilters = true,
  }) async {
    final repo = ref.read(mentorRepositoryProvider);
    final profileState = ref.read(profileSetupProvider);
    final locality = _localityController.text.trim();
    return repo.getOnboardingMentorCandidates(
      query: query,
      locality: includeLocationFilters && locality.isNotEmpty ? locality : null,
      latitude: includeLocationFilters ? profileState.latitude : null,
      longitude: includeLocationFilters ? profileState.longitude : null,
    );
  }

  Future<void> _showMentorDetailsSheet(bool hasMentor) async {
    final sheetSearchController = TextEditingController(
      text: _mentorSearchController.text,
    );
    var sheetCandidates = <MentorCandidateModel>[];
    var sheetLoading = true;
    var sheetInitialized = false;
    var includeLocationFilters = !hasMentor;

    Future<void> loadSheetCandidates(
      void Function(void Function()) sheetSetState, {
      String? query,
      bool? useLocationFilters,
    }) async {
      sheetSetState(() => sheetLoading = true);
      try {
        includeLocationFilters = useLocationFilters ?? includeLocationFilters;
        final candidates = await _fetchMentorCandidates(
          query: query,
          includeLocationFilters: includeLocationFilters,
        );
        if (!mounted) return;
        sheetSetState(() {
          sheetCandidates = candidates;
          sheetLoading = false;
        });
      } catch (_) {
        if (!mounted) return;
        sheetSetState(() => sheetLoading = false);
      }
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      barrierColor: Colors.black.withValues(alpha: 0.24),
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width,
        maxHeight: MediaQuery.sizeOf(context).height,
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, sheetSetState) {
          if (!sheetInitialized) {
            sheetInitialized = true;
            Future.microtask(
              () =>
                  loadSheetCandidates(sheetSetState, query: _mentorSearchQuery),
            );
          }

          return SizedBox(
            width: double.infinity,
            height: MediaQuery.sizeOf(sheetContext).height,
            child: Column(
              children: [
                _FullScreenSheetHeader(
                  title: hasMentor
                      ? tr('additional_details.mentor_name_label')
                      : tr('additional_details.request_mentor_title'),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      20,
                      20,
                      20 + MediaQuery.of(sheetContext).viewInsets.bottom,
                    ),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (hasMentor)
                          _buildKnownMentorSheet(
                            sheetContext,
                            sheetSetState,
                            sheetSearchController,
                            sheetCandidates,
                            sheetLoading,
                            loadSheetCandidates,
                          )
                        else
                          _buildAutoMentorSheet(
                            sheetContext,
                            sheetSetState,
                            sheetSearchController,
                            sheetCandidates,
                            sheetLoading,
                            includeLocationFilters,
                            loadSheetCandidates,
                          ),
                      ],
                    ),
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          _applyMentorSelection(hasMentor);
                          Navigator.pop(sheetContext);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: const NeoLedgeBorder(
                            ledgeColor: Color(0xFF0A3A6E),
                          ),
                        ),
                        child: Text(tr('common.confirm')),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
    sheetSearchController.dispose();
  }

  Widget _buildKnownMentorSheet(
    BuildContext sheetContext,
    void Function(void Function()) sheetSetState,
    TextEditingController searchController,
    List<MentorCandidateModel> candidates,
    bool loading,
    Future<void> Function(
      void Function(void Function()) sheetSetState, {
      String? query,
      bool? useLocationFilters,
    })
    loadCandidates,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        tr('additional_details.mentor_name_label'),
        style: Theme.of(
          sheetContext,
        ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 16),
      _buildMentorSearchField(searchController, (value) {
        _mentorSearchQuery = value.trim();
        _mentorSearchController.text = value;
        loadCandidates(sheetSetState, query: _mentorSearchQuery);
      }),
      const SizedBox(height: 12),
      _buildMentorCandidateList(sheetContext, candidates, loading),
    ],
  );

  Widget _buildAutoMentorSheet(
    BuildContext sheetContext,
    void Function(void Function()) sheetSetState,
    TextEditingController searchController,
    List<MentorCandidateModel> candidates,
    bool loading,
    bool includeLocationFilters,
    Future<void> Function(
      void Function(void Function()) sheetSetState, {
      String? query,
      bool? useLocationFilters,
    })
    loadCandidates,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        tr('additional_details.request_mentor_title'),
        style: Theme.of(
          sheetContext,
        ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 12),
      Text(
        tr('additional_details.request_mentor_info'),
        style: const TextStyle(color: Colors.grey),
      ),
      const SizedBox(height: 20),
      OutlinedButton.icon(
        onPressed: _loadingLocation
            ? null
            : () async {
                await _useCurrentLocation();
                if (!mounted) return;
                await loadCandidates(
                  sheetSetState,
                  query: _mentorSearchQuery,
                  useLocationFilters: true,
                );
              },
        icon: _loadingLocation
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.my_location_rounded),
        label: Text(tr('additional_details.use_current_location')),
      ),
      if (_locationMessageKey != null) ...[
        const SizedBox(height: 8),
        Text(
          tr(_locationMessageKey!),
          style: TextStyle(
            color: _locationMessageKey == 'additional_details.location_enabled'
                ? Colors.green.shade700
                : Colors.orange.shade800,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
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
          border: NeoInputBorder(borderRadius: BorderRadius.circular(12)),
          filled: true,
          fillColor: Colors.grey.shade50,
        ),
        onChanged: (_) {
          loadCandidates(sheetSetState, query: _mentorSearchQuery);
        },
      ),
      const SizedBox(height: 16),
      _buildMentorSearchField(searchController, (value) {
        _mentorSearchQuery = value.trim();
        _mentorSearchController.text = value;
        loadCandidates(sheetSetState, query: _mentorSearchQuery);
      }),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: Text(
              tr('additional_details.suggested_mentors'),
              style: Theme.of(
                sheetContext,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          TextButton(
            onPressed: includeLocationFilters
                ? () => loadCandidates(
                    sheetSetState,
                    query: _mentorSearchQuery,
                    useLocationFilters: false,
                  )
                : null,
            child: Text(tr('additional_details.show_all_mentors')),
          ),
        ],
      ),
      _buildMentorCandidateList(sheetContext, candidates, loading),
      const SizedBox(height: 16),
      SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: () => _requestMentorAssignment(sheetContext),
          icon: const Icon(Icons.assignment_ind_outlined),
          label: Text(
            tr('additional_details.request_assignment_without_choice'),
          ),
        ),
      ),
    ],
  );

  Widget _buildMentorSearchField(
    TextEditingController controller,
    ValueChanged<String> onChanged,
  ) => TextField(
    controller: controller,
    decoration: InputDecoration(
      hintText: tr('additional_details.mentor_name_hint'),
      prefixIcon: const Icon(Icons.search),
      border: NeoInputBorder(borderRadius: BorderRadius.circular(12)),
      filled: true,
      fillColor: Colors.grey.shade50,
    ),
    onChanged: onChanged,
  );

  Widget _buildMentorCandidateList(
    BuildContext sheetContext,
    List<MentorCandidateModel> candidates,
    bool loading,
  ) {
    if (loading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: CircularProgressIndicator(),
        ),
      );
    }
    if (candidates.isEmpty) {
      return Text(
        tr('additional_details.no_mentors_found'),
        style: TextStyle(color: Colors.grey.shade600),
      );
    }
    return ListView.separated(
      primary: false,
      shrinkWrap: true,
      itemCount: candidates.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final candidate = candidates[index];
        final isSelected = _selectedMentorId == candidate.mentorProfileId;
        return InkWell(
          onTap: () => _selectMentorCandidate(candidate),
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                ProfileAvatar(
                  size: 36,
                  photoUrl: candidate.photoUrl,
                  initials: _mentorInitials(candidate.displayName),
                  useGradientBackground: false,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        candidate.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        softWrap: false,
                        style: Theme.of(sheetContext).textTheme.bodyLarge
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        candidate.villageName?.isNotEmpty == true
                            ? candidate.villageName!
                            : tr('additional_details.select_suggested_mentor'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        softWrap: false,
                        style: Theme.of(sheetContext).textTheme.bodySmall
                            ?.copyWith(color: Colors.blueGrey.shade500),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  isSelected
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  color: isSelected ? AppColors.primary : Colors.grey.shade400,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _selectMentorCandidate(MentorCandidateModel candidate) {
    setState(() {
      _selectedMentorId = candidate.mentorProfileId;
      _selectedMentorName = candidate.displayName;
      _hasMentor = true;
      _assignmentRequested = false;
    });
    ref
        .read(profileSetupProvider.notifier)
        .setManualMentor(candidate.mentorProfileId);
  }

  String _mentorInitials(String displayName) {
    final parts = displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return '${parts.first.characters.first}${parts.last.characters.first}'
        .toUpperCase();
  }

  Widget _buildProfileLocationFields(ProfileSetupState profileState) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        tr('additional_details.profile_location_title'),
        style: Theme.of(
          context,
        ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 8),
      Text(
        tr('additional_details.profile_location_subtitle'),
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: Colors.blueGrey),
      ),
      const SizedBox(height: 20),
      InkWell(
        onTap: _selectOperatingCountry,
        borderRadius: BorderRadius.circular(12),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: tr('additional_details.country_label'),
            prefixIcon: const Icon(Icons.public),
            suffixIcon: const Icon(Icons.arrow_drop_down),
            border: NeoInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: Text(
            _selectedCountry == null
                ? tr('additional_details.country_hint')
                : '${_selectedCountry!.flag} ${_selectedCountry!.name}',
            style: TextStyle(
              color: _selectedCountry == null ? Colors.blueGrey : Colors.black,
            ),
          ),
        ),
      ),
      const SizedBox(height: 16),
      TextField(
        controller: _cityController,
        textCapitalization: TextCapitalization.words,
        autofillHints: const [AutofillHints.addressCity],
        decoration: InputDecoration(
          labelText: tr('additional_details.city_label'),
          hintText: tr('additional_details.city_hint'),
          helperText: profileState.countryCode == 'CH'
              ? tr('additional_details.swiss_city_hint')
              : null,
          prefixIcon: const Icon(Icons.location_city_outlined),
          border: NeoInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(profileSetupProvider);
    final currentUserAsync = ref.watch(currentUserProvider);
    final otpUser = ref.watch(otpProvider.select((state) => state.user));
    final currentUser = currentUserAsync.valueOrNull ?? otpUser;
    final requiresMentorSelection = currentUser?.isMentee ?? true;
    if (currentUser != null) {
      _initializeProfileLocation(
        countryCode: currentUser.countryCode,
        city: currentUser.city,
      );
    }
    final canSubmit =
        profileState.isLocationComplete &&
        (!requiresMentorSelection ||
            (profileState.isMentorSelectionComplete &&
                profileState.isEligibleMenteeAge));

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
              maxLength: 1000,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: tr('additional_details.bio_hint'),
                prefixIcon: const Padding(
                  padding: EdgeInsets.only(bottom: 48),
                  child: Icon(Icons.edit_note_outlined),
                ),
                border: NeoInputBorder(borderRadius: BorderRadius.circular(12)),
                filled: true,
                fillColor: Colors.grey.shade50,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
              ),
            ),
            const SizedBox(height: 32),
            _buildProfileLocationFields(profileState),
            if (requiresMentorSelection) ...[
              const SizedBox(height: 24),
              TextField(
                controller: _ageController,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: tr('additional_details.age_label'),
                  hintText: tr('additional_details.age_hint'),
                  helperText: tr('additional_details.age_help'),
                  prefixIcon: const Icon(Icons.cake_outlined),
                  border: NeoInputBorder(
                    borderRadius: BorderRadius.circular(12),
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
              if (context.isCompactWidth)
                Column(
                  children: [
                    _buildOptionButton(tr('additional_details.yes'), true),
                    const SizedBox(height: 12),
                    _buildOptionButton(tr('additional_details.no'), false),
                  ],
                )
              else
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
              const SizedBox(height: 12),
              _buildOptionButton(
                tr('additional_details.continue_without_mentor'),
                null,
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
              if (_hasMentor == false && _assignmentRequested) ...[
                const SizedBox(height: 12),
                Text(
                  tr('additional_details.assignment_requested_hint'),
                  style: TextStyle(
                    color: Colors.green.shade700,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              if (_hasMentor == false &&
                  !_assignmentRequested &&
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
              if (_hasMentor == false &&
                  !_assignmentRequested &&
                  profileState.latitude != null &&
                  profileState.longitude != null) ...[
                const SizedBox(height: 12),
                Text(
                  tr('additional_details.auto_assignment_gps'),
                  style: TextStyle(
                    color: Colors.green.shade700,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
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
                    : () => _submitProfile(
                        requiresMentorSelection: requiresMentorSelection,
                      ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: const NeoLedgeBorder(ledgeColor: Color(0xFF0A3A6E)),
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
      color: isActive ? AppColors.primary : Colors.grey.withValues(alpha: 0.3),
      borderRadius: BorderRadius.circular(2),
    ),
  );

  Widget _buildOptionButton(String label, bool? value) {
    final isSelected = value == null
        ? ref.watch(
                profileSetupProvider.select((s) => s.mentorSelectionMode),
              ) ==
              'skip'
        : _hasMentor == value;
    return InkWell(
      onTap: value == null
          ? _continueWithoutMentor
          : () => _showMentorDetailsSheet(value),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.primary : Colors.grey.shade300,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ),
    );
  }
}

class _FullScreenSheetHeader extends StatelessWidget {
  const _FullScreenSheetHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
        ),
        IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.close),
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
        ),
      ],
    ),
  );
}
