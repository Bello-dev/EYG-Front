import 'dart:typed_data';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mentor_her/core/di/current_user_provider.dart';
import 'package:mentor_her/core/layout/responsive.dart';
import 'package:mentor_her/core/router/app_router.dart';
import 'package:mentor_her/core/theme/app_colors.dart';
import 'package:mentor_her/core/widgets/auth_page_shell.dart';
import 'package:mentor_her/features/auth/model/user_model.dart';
import 'package:mentor_her/features/auth/providers/otp_provider.dart';
import 'package:mentor_her/features/auth/providers/profile_setup_provider.dart';

/// Profile Setup View
///
/// Collects display name, first name, last name for the backend
/// POST /auth/complete-profile/ endpoint.
class ProfileSetupView extends ConsumerStatefulWidget {
  const ProfileSetupView({super.key});

  @override
  ConsumerState<ProfileSetupView> createState() => _ProfileSetupViewState();
}

class _ProfileSetupViewState extends ConsumerState<ProfileSetupView> {
  final TextEditingController _displayNameController = TextEditingController();
  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();
  Uint8List? _selectedImageBytes;
  String? _selectedLanguage = 'en';
  bool _identityInitialized = false;

  static const _languageOptions = ['en', 'fr'];

  @override
  void initState() {
    super.initState();
    _displayNameController.addListener(_syncToProvider);
    _firstNameController.addListener(_syncToProvider);
    _lastNameController.addListener(_syncToProvider);
  }

  void _syncToProvider() {
    final displayName = _displayNameController.text.trim();
    final firstName = _firstNameController.text.trim();
    final lastName = _lastNameController.text.trim();
    ref
        .read(profileSetupProvider.notifier)
        .setNameFields(
          displayName: displayName,
          firstName: firstName,
          lastName: lastName,
        );
    setState(() {}); // Rebuild button state
  }

  void _initializeIdentity(UserModel? user) {
    if (_identityInitialized || user == null) return;
    _identityInitialized = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_displayNameController.text.isEmpty &&
          user.displayName.isNotEmpty &&
          user.displayName != user.phone) {
        _displayNameController.text = user.displayName;
      }
      if (_firstNameController.text.isEmpty) {
        _firstNameController.text = user.firstName ?? '';
      }
      if (_lastNameController.text.isEmpty) {
        _lastNameController.text = user.lastName ?? '';
      }
    });
  }

  void _pickImage() async {
    try {
      final image = await _imagePicker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        final bytes = await image.readAsBytes();
        final mimeType = image.mimeType ?? _guessImageMimeType(image.name);
        if (mimeType == null) {
          throw UnsupportedError('Unsupported image type');
        }
        ref
            .read(profileSetupProvider.notifier)
            .setProfilePhoto(
              bytes: bytes,
              filename: image.name,
              mimeType: mimeType,
            );
        setState(() {
          _selectedImageBytes = bytes;
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr('profile_setup.image_error'))));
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

  void _continue() {
    // Navigate to additional details (bio + submit)
    context.push(RoutePaths.additionalDetails);
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(currentUserProvider).valueOrNull;
    final otpUser = ref.watch(otpProvider.select((state) => state.user));
    _initializeIdentity(currentUser ?? otpUser);
    final profileState = ref.watch(profileSetupProvider);
    final selectedImageBytes =
        _selectedImageBytes ?? profileState.profilePhotoBytes;

    final avatarSize = context.responsiveValue(compact: 96.0, medium: 120.0);

    return AuthPageShell(
      appBar: AppBar(
        title: Text(
          tr('profile_setup.app_title'),
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => context.pop(),
        ),
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      body: ResponsiveScrollPage(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              tr('profile_setup.title'),
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              tr('profile_setup.subtitle'),
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: Colors.blueGrey),
            ),

            SizedBox(height: context.isCompactHeight ? 24 : 40),

            Center(
              child: GestureDetector(
                onTap: _pickImage,
                child: Stack(
                  children: [
                    Container(
                      width: avatarSize,
                      height: avatarSize,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        border: Border.all(color: Colors.lightBlue.shade100),
                      ),
                      child: selectedImageBytes != null
                          ? ClipOval(
                              child: Image.memory(
                                selectedImageBytes,
                                fit: BoxFit.cover,
                                width: avatarSize,
                                height: avatarSize,
                              ),
                            )
                          : const Icon(
                              Icons.add_a_photo_outlined,
                              size: 40,
                              color: Color(0xFF2CB5EA),
                            ),
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: const BoxDecoration(
                          color: Color(0xFF2CB5EA),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.edit,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 32),

            // Display Name (required by backend)
            Text(
              tr('profile_setup.display_name_label'),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.blueGrey,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _displayNameController,
              decoration: InputDecoration(
                hintText: tr('profile_setup.display_name_hint'),
                prefixIcon: const Icon(Icons.person_outline),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
              ),
            ),

            const SizedBox(height: 24),

            // First Name
            Text(
              tr('profile_setup.first_name_label'),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.blueGrey,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _firstNameController,
              decoration: InputDecoration(
                hintText: tr('profile_setup.first_name_hint'),
                prefixIcon: const Icon(Icons.badge_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Last Name
            Text(
              tr('profile_setup.last_name_label'),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.blueGrey,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _lastNameController,
              decoration: InputDecoration(
                hintText: tr('profile_setup.last_name_hint'),
                prefixIcon: const Icon(Icons.badge_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Language Dropdown
            Text(
              tr('profile_setup.language_label'),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.blueGrey,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(12),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedLanguage,
                  isExpanded: true,
                  icon: const Icon(Icons.keyboard_arrow_down),
                  items: _languageOptions
                      .map(
                        (languageCode) => DropdownMenuItem(
                          value: languageCode,
                          child: Row(
                            children: [
                              const Icon(
                                Icons.language,
                                color: Colors.blueGrey,
                                size: 20,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                languageCode == 'fr'
                                    ? tr('settings.french')
                                    : tr('settings.english'),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedLanguage = value;
                    });
                  },
                ),
              ),
            ),

            // Error message
            if (profileState.errorMessage != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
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
            ],

            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _displayNameController.text.trim().isNotEmpty
                    ? _continue
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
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
                child: Text(tr('profile_setup.continue')),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _displayNameController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    super.dispose();
  }
}
