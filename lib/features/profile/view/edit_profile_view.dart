import 'dart:typed_data';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl_phone_field/countries.dart';
import 'package:mentor_her/core/layout/responsive.dart';
import 'package:mentor_her/features/auth/widgets/country_selector_bottom_sheet.dart';

import '../../../core/di/current_user_provider.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/local_cached_image.dart';

/// Edit Profile View — PATCH /auth/profile/
class EditProfileView extends ConsumerStatefulWidget {
  const EditProfileView({super.key});

  @override
  ConsumerState<EditProfileView> createState() => _EditProfileViewState();
}

class _EditProfileViewState extends ConsumerState<EditProfileView> {
  final _formKey = GlobalKey<FormState>();
  final _displayNameCtrl = TextEditingController();
  final _firstNameCtrl = TextEditingController();
  final _lastNameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _countryFieldKey = GlobalKey<FormFieldState<Country>>();
  final ImagePicker _imagePicker = ImagePicker();

  bool _isLoading = false;
  String? _errorMessage;
  bool _initialised = false;
  String? _photoUrl;
  Country? _selectedCountry;
  Uint8List? _selectedPhotoBytes;
  String? _selectedPhotoFilename;
  String? _selectedPhotoMimeType;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialised) {
      _initialised = true;
      _loadCurrentUser();
    }
  }

  Future<void> _loadCurrentUser() async {
    setState(() => _isLoading = true);
    try {
      final user = await ref.read(currentUserProvider.future);
      if (user != null) {
        _displayNameCtrl.text = user.displayName;
        _firstNameCtrl.text = user.firstName ?? '';
        _lastNameCtrl.text = user.lastName ?? '';
        _emailCtrl.text = user.email ?? '';
        _bioCtrl.text = user.bio ?? '';
        _cityCtrl.text = user.city;
        _selectedCountry = _countryByCode(user.countryCode);
        _photoUrl = user.photoUrl;
      }
    } catch (_) {
      // Silently fail — fields stay empty for fresh entry
    }
    if (mounted) setState(() => _isLoading = false);
  }

  @override
  void dispose() {
    _displayNameCtrl.dispose();
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _emailCtrl.dispose();
    _bioCtrl.dispose();
    _cityCtrl.dispose();
    super.dispose();
  }

  Country? _countryByCode(String code) {
    final normalized = code.trim().toUpperCase();
    for (final country in countries) {
      if (country.code.toUpperCase() == normalized) return country;
    }
    return null;
  }

  Future<void> _selectCountry() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => CountrySelectorBottomSheet(
        selectedCountry: _selectedCountry,
        showDialCode: false,
        onCountrySelected: (country) {
          setState(() => _selectedCountry = country);
          _countryFieldKey.currentState?.didChange(country);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    appBar: AppBar(
      title: Text(tr('profile.edit_title')),
      backgroundColor: AppColors.background,
    ),
    body: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.background,
            AppColors.surfaceTint,
            AppColors.backgroundWarm,
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: context.listPagePadding,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.08),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.07),
                          blurRadius: 28,
                          offset: const Offset(0, 14),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Center(
                          child: Semantics(
                            button: true,
                            label: tr('profile.change_photo'),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: _pickPhoto,
                              child: Stack(
                                children: [
                                  _ProfilePhotoPreview(
                                    selectedBytes: _selectedPhotoBytes,
                                    photoUrl: _photoUrl,
                                  ),
                                  Positioned(
                                    bottom: 0,
                                    right: 0,
                                    child: Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: AppColors.surface,
                                          width: 2,
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.camera_alt_rounded,
                                        size: 18,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextButton.icon(
                          onPressed: _isLoading ? null : _pickPhoto,
                          icon: const Icon(Icons.photo_camera_outlined),
                          label: Text(tr('profile.change_photo')),
                        ),
                        const SizedBox(height: 28),
                        _field(
                          controller: _displayNameCtrl,
                          label: tr('profile.display_name'),
                          icon: Icons.badge_outlined,
                          required: true,
                        ),
                        const SizedBox(height: 16),
                        _field(
                          controller: _firstNameCtrl,
                          label: tr('profile.first_name'),
                          icon: Icons.person_outline_rounded,
                        ),
                        const SizedBox(height: 16),
                        _field(
                          controller: _lastNameCtrl,
                          label: tr('profile.last_name'),
                          icon: Icons.person_outline_rounded,
                        ),
                        const SizedBox(height: 16),
                        _field(
                          controller: _emailCtrl,
                          label: tr('profile.email'),
                          icon: Icons.email_outlined,
                          keyboardType: TextInputType.emailAddress,
                        ),
                        const SizedBox(height: 16),
                        FormField<Country>(
                          key: _countryFieldKey,
                          initialValue: _selectedCountry,
                          validator: (value) => value == null
                              ? tr(
                                  'profile.field_required',
                                  namedArgs: {'label': tr('profile.country')},
                                )
                              : null,
                          builder: (field) => InkWell(
                            onTap: _selectCountry,
                            borderRadius: BorderRadius.circular(18),
                            child: InputDecorator(
                              decoration: InputDecoration(
                                labelText: tr('profile.country'),
                                errorText: field.errorText,
                                prefixIcon: const Icon(Icons.public),
                                suffixIcon: const Icon(Icons.arrow_drop_down),
                                filled: true,
                                fillColor: AppColors.surfaceVariant,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(18),
                                ),
                              ),
                              child: Text(
                                _selectedCountry == null
                                    ? tr('profile.country_hint')
                                    : '${_selectedCountry!.flag} '
                                          '${_selectedCountry!.name}',
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        _field(
                          controller: _cityCtrl,
                          label: tr('profile.city'),
                          icon: Icons.location_city_outlined,
                          required: true,
                        ),
                        const SizedBox(height: 16),
                        _field(
                          controller: _bioCtrl,
                          label: tr('profile.bio'),
                          icon: Icons.info_outline_rounded,
                          maxLines: 3,
                        ),
                        const SizedBox(height: 32),
                        FilledButton.icon(
                          onPressed: _isLoading ? null : _save,
                          icon: const Icon(Icons.check_rounded),
                          label: Text(tr('profile.save_changes')),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            minimumSize: const Size.fromHeight(52),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                        ),
                        if (_errorMessage != null) ...[
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.error.withValues(alpha: 0.08),
                              border: Border.all(
                                color: AppColors.error.withValues(alpha: 0.2),
                              ),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.error_outline,
                                  color: AppColors.error,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    _errorMessage!,
                                    style: const TextStyle(
                                      color: AppColors.error,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
    ),
  );

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool required = false,
    TextInputType? keyboardType,
    int maxLines = 1,
  }) => TextFormField(
    controller: controller,
    keyboardType: keyboardType,
    maxLines: maxLines,
    textCapitalization: TextCapitalization.words,
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      filled: true,
      fillColor: AppColors.surfaceVariant,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(
          color: AppColors.primary.withValues(alpha: 0.08),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(
          color: AppColors.primary.withValues(alpha: 0.08),
        ),
      ),
    ),
    validator: required
        ? (v) => (v == null || v.trim().isEmpty)
              ? tr('profile.field_required', namedArgs: {'label': label})
              : null
        : null,
  );

  Future<void> _pickPhoto() async {
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 88,
      );
      if (image == null) return;

      final bytes = await image.readAsBytes();
      final mimeType = image.mimeType ?? _guessImageMimeType(image.name);
      if (mimeType == null) {
        throw UnsupportedError('Unsupported image type');
      }

      setState(() {
        _selectedPhotoBytes = bytes;
        _selectedPhotoFilename = image.name;
        _selectedPhotoMimeType = mimeType;
        _errorMessage = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorMessage = tr('profile.image_error'));
    }
  }

  String? _guessImageMimeType(String filename) {
    final normalized = filename.toLowerCase();
    if (normalized.endsWith('.jpg') || normalized.endsWith('.jpeg')) {
      return 'image/jpeg';
    }
    if (normalized.endsWith('.png')) return 'image/png';
    if (normalized.endsWith('.webp')) return 'image/webp';
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final repo = ref.read(authRepositoryProvider);
      var photoUrl = _photoUrl;
      if (_selectedPhotoBytes != null &&
          _selectedPhotoFilename != null &&
          _selectedPhotoMimeType != null) {
        photoUrl = await repo.uploadProfilePhoto(
          bytes: _selectedPhotoBytes!,
          filename: _selectedPhotoFilename!,
          mimeType: _selectedPhotoMimeType!,
        );
      }

      await repo.updateProfile(
        displayName: _displayNameCtrl.text.trim(),
        firstName: _firstNameCtrl.text.trim().isNotEmpty
            ? _firstNameCtrl.text.trim()
            : null,
        lastName: _lastNameCtrl.text.trim().isNotEmpty
            ? _lastNameCtrl.text.trim()
            : null,
        email: _emailCtrl.text.trim().isNotEmpty
            ? _emailCtrl.text.trim()
            : null,
        bio: _bioCtrl.text.trim().isNotEmpty ? _bioCtrl.text.trim() : null,
        photoUrl: photoUrl,
        countryCode: _selectedCountry!.code,
        city: _cityCtrl.text.trim(),
      );

      if (mounted) {
        ref.invalidate(currentUserProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr('profile.update_success')),
            backgroundColor: AppColors.success,
          ),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = tr('profile.update_failed');
        });
      }
    }
  }
}

class _ProfilePhotoPreview extends StatelessWidget {
  const _ProfilePhotoPreview({this.selectedBytes, this.photoUrl});

  final Uint8List? selectedBytes;
  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    final url = photoUrl?.trim() ?? '';
    return Container(
      width: 104,
      height: 104,
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      clipBehavior: Clip.antiAlias,
      child: selectedBytes != null
          ? Image.memory(selectedBytes!, fit: BoxFit.cover)
          : url.isNotEmpty
          ? LocalCachedImage(
              url: url,
              cacheKey: 'edit-profile-avatar-${_stableAssetToken(url)}',
              width: 104,
              height: 104,
              fit: BoxFit.cover,
              fallback: const _ProfilePhotoFallback(),
            )
          : const _ProfilePhotoFallback(),
    );
  }

  static String _stableAssetToken(String value) => value.codeUnits
      .fold<int>(0x811c9dc5, (hash, codeUnit) {
        final next = hash ^ codeUnit;
        return (next * 0x01000193) & 0x7fffffff;
      })
      .toRadixString(16)
      .padLeft(8, '0');
}

class _ProfilePhotoFallback extends StatelessWidget {
  const _ProfilePhotoFallback();

  @override
  Widget build(BuildContext context) =>
      const Icon(Icons.person_rounded, size: 48, color: AppColors.primary);
}
