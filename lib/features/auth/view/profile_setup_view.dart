import 'dart:typed_data';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl_phone_field/countries.dart';
import 'package:omundu/core/di/current_user_provider.dart';
import 'package:omundu/core/layout/responsive.dart';
import 'package:omundu/core/router/app_router.dart';
import 'package:omundu/core/theme/app_colors.dart';
import 'package:omundu/core/widgets/auth_page_shell.dart';
import 'package:omundu/features/auth/model/user_model.dart';
import 'package:omundu/features/auth/providers/otp_provider.dart';
import 'package:omundu/features/auth/providers/profile_setup_provider.dart';
import 'package:omundu/features/auth/widgets/country_selector_bottom_sheet.dart';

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
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();
  Uint8List? _selectedImageBytes;
  String? _selectedLanguage = 'en';
  bool _identityInitialized = false;
  late Country _selectedCountry;

  static const _languageOptions = ['en', 'fr'];

  @override
  void initState() {
    super.initState();
    _displayNameController.addListener(_syncToProvider);
    _firstNameController.addListener(_syncToProvider);
    _lastNameController.addListener(_syncToProvider);
    _emailController.addListener(_syncToProvider);
    _phoneController.addListener(_syncToProvider);
    _selectedCountry = countries.firstWhere(
      (country) => country.code == 'CM',
      orElse: () => countries.first,
    );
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
    ref
        .read(profileSetupProvider.notifier)
        .setContactFields(email: _normalizedEmail(), phone: _composedPhone());
    setState(() {}); // Rebuild button state
  }

  String _normalizedEmail() => _emailController.text.trim().toLowerCase();

  String _nationalPhoneDigits() {
    final digits = _phoneController.text.replaceAll(RegExp(r'\D'), '');
    final dial = _selectedCountry.dialCode;
    var national = digits;
    if (national.startsWith(dial)) {
      national = national.substring(dial.length);
    }
    return national.replaceFirst(RegExp(r'^0+'), '');
  }

  String _composedPhone() {
    final national = _nationalPhoneDigits();
    if (national.isEmpty) return '';
    return '+${_selectedCountry.dialCode}$national';
  }

  bool _isValidEmailFormat(String email) {
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );
    return emailRegex.hasMatch(email);
  }

  bool _isValidPhone() {
    final national = _nationalPhoneDigits();
    return national.length >= _selectedCountry.minLength &&
        national.length <= _selectedCountry.maxLength;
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
      if (_emailController.text.isEmpty && user.hasRealEmail) {
        _emailController.text = user.email ?? '';
      }
    });
  }

  Future<void> _selectPhoneCountry() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width,
        maxHeight: MediaQuery.sizeOf(context).height,
      ),
      builder: (context) => CountrySelectorBottomSheet(
        selectedCountry: _selectedCountry,
        onCountrySelected: (country) {
          setState(() => _selectedCountry = country);
          _syncToProvider();
        },
      ),
    );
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
    _syncToProvider();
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
    final identityUser = currentUser ?? otpUser;
    final needsPhone = identityUser != null && !identityUser.hasRealPhone;
    final needsEmail = identityUser != null && !identityUser.hasRealEmail;
    final canContinue =
        identityUser != null &&
        _displayNameController.text.trim().isNotEmpty &&
        (!needsPhone || _isValidPhone()) &&
        (!needsEmail || _isValidEmailFormat(_normalizedEmail()));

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
                              color: AppColors.primary,
                            ),
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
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

            if (needsPhone) ...[
              const SizedBox(height: 24),
              _buildPhoneContactField(),
            ],
            if (needsEmail) ...[
              const SizedBox(height: 24),
              _buildEmailContactField(),
            ],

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
                              Expanded(
                                child: Text(
                                  languageCode == 'fr'
                                      ? tr('settings.french')
                                      : tr('settings.english'),
                                  overflow: TextOverflow.ellipsis,
                                ),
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
                onPressed: canContinue ? _continue : null,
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
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  InputDecoration _outlineDecoration({
    required String hintText,
    required Widget prefixIcon,
  }) => InputDecoration(
    hintText: hintText,
    prefixIcon: prefixIcon,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: Colors.grey.shade300),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: Colors.grey.shade300),
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
  );

  Widget _fieldLabel(String text) => Text(
    text,
    style: Theme.of(context).textTheme.labelSmall?.copyWith(
      fontWeight: FontWeight.bold,
      color: Colors.blueGrey,
    ),
  );

  Widget _buildEmailContactField() {
    final typed = _emailController.text.trim();
    final showInvalid =
        typed.isNotEmpty && !_isValidEmailFormat(_normalizedEmail());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _fieldLabel(tr('profile_setup.email_label')),
        const SizedBox(height: 8),
        Text(
          tr('profile_setup.contact_email_subtitle'),
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: Colors.blueGrey, height: 1.35),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('profileSetupEmailField'),
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          autocorrect: false,
          decoration: _outlineDecoration(
            hintText: tr('auth.email_hint'),
            prefixIcon: const Icon(Icons.mail_outline_rounded),
          ),
        ),
        if (showInvalid) ...[
          const SizedBox(height: 8),
          Text(
            tr('auth.email_invalid'),
            style: TextStyle(color: Colors.red.shade600, fontSize: 12),
          ),
        ],
      ],
    );
  }

  Widget _buildPhoneContactField() {
    final typed = _phoneController.text.trim();
    final showInvalid = typed.isNotEmpty && !_isValidPhone();
    final stackVertically = MediaQuery.sizeOf(context).width < 400;
    final countryPicker = InkWell(
      onTap: _selectPhoneCountry,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '+${_selectedCountry.dialCode}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
          ],
        ),
      ),
    );
    final phoneField = TextField(
      key: const Key('profileSetupPhoneField'),
      controller: _phoneController,
      keyboardType: TextInputType.phone,
      autofillHints: const [AutofillHints.telephoneNumber],
      decoration: _outlineDecoration(
        hintText: tr('auth.phone_hint'),
        prefixIcon: const Icon(Icons.phone_outlined),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _fieldLabel(tr('profile_setup.phone_label')),
        const SizedBox(height: 8),
        Text(
          tr('profile_setup.contact_phone_subtitle'),
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: Colors.blueGrey, height: 1.35),
        ),
        const SizedBox(height: 12),
        if (stackVertically) ...[
          countryPicker,
          const SizedBox(height: 8),
          phoneField,
        ] else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              countryPicker,
              const SizedBox(width: 8),
              Expanded(child: phoneField),
            ],
          ),
        if (showInvalid) ...[
          const SizedBox(height: 8),
          Text(
            tr('auth.phone_required'),
            style: TextStyle(color: Colors.red.shade600, fontSize: 12),
          ),
        ],
      ],
    );
  }
}
