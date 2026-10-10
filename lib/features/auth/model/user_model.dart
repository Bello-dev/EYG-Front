/// User Model
///
/// Matches the Django backend `/auth/me/` response format.
/// All JSON keys are camelCase from the backend.
library;

import 'package:easy_localization/easy_localization.dart';

class UserModel {
  /// Creates a user model
  const UserModel({
    required this.id,
    required this.phone,
    this.email,
    required this.displayName,
    this.firstName,
    this.lastName,
    this.photoUrl,
    this.bio,
    this.countryCode = '',
    this.city = '',
    required this.role,
    this.dateOfBirth,
    required this.createdAt,
    required this.updatedAt,
    this.profileComplete = false,
    this.isBanned = false,
    this.passwordIsSet = false,
    this.passwordPinSet = false,
    this.germsBalance = 0,
  });

  /// Creates an empty user model (for initial state)
  factory UserModel.empty() => UserModel(
    id: '',
    phone: '',
    displayName: '',
    role: UserRole.mentee,
    createdAt: DateTime.now(),
    updatedAt: DateTime.now(),
  );

  /// Creates a user from backend JSON (camelCase keys)
  factory UserModel.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as String? ?? '';
    final phone =
        json['phone'] as String? ??
        json['phone_number'] as String? ??
        json['phoneNumber'] as String? ??
        '';
    final email = json['email'] as String?;
    final rawDisplayName =
        json['displayName'] as String? ?? json['display_name'] as String?;
    final displayName =
        (rawDisplayName != null && rawDisplayName.trim().isNotEmpty)
        ? rawDisplayName
        : (UserModel._looksLikeRealPhone(phone) ? phone : '');
    final firstName =
        json['firstName'] as String? ?? json['first_name'] as String?;
    final lastName =
        json['lastName'] as String? ?? json['last_name'] as String?;
    final photoUrl =
        json['photoUrl'] as String? ?? json['photo_url'] as String?;
    final bio = json['bio'] as String?;
    final countryCode =
        json['countryCode'] as String? ?? json['country_code'] as String? ?? '';
    final city = json['city'] as String? ?? '';
    final role = UserRole.fromString(json['role'] as String? ?? 'MENTOR');
    final dateOfBirth = json['dateOfBirth'] != null
        ? DateTime.tryParse(json['dateOfBirth'] as String)
        : null;
    final createdAtRaw =
        json['createdAt'] as String? ?? json['created_at'] as String?;
    final updatedAtRaw =
        json['updatedAt'] as String? ?? json['updated_at'] as String?;
    final createdAt = createdAtRaw != null
        ? DateTime.tryParse(createdAtRaw) ?? DateTime.now()
        : DateTime.now();
    final updatedAt = updatedAtRaw != null
        ? DateTime.tryParse(updatedAtRaw) ?? DateTime.now()
        : DateTime.now();
    final profileComplete =
        json['profileComplete'] == true || json['profile_complete'] == true;
    final isBanned = json['isBanned'] == true || json['is_banned'] == true;

    return UserModel(
      id: id,
      phone: phone,
      email: email,
      displayName: displayName,
      firstName: firstName,
      lastName: lastName,
      photoUrl: photoUrl,
      bio: bio,
      countryCode: countryCode,
      city: city,
      role: role,
      dateOfBirth: dateOfBirth,
      createdAt: createdAt,
      updatedAt: updatedAt,
      profileComplete: profileComplete,
      isBanned: isBanned,
      passwordIsSet:
          json['passwordIsSet'] == true || json['password_is_set'] == true,
      passwordPinSet:
          json['passwordPinSet'] == true || json['password_pin_set'] == true,
      germsBalance:
          (json['germsBalance'] as num?)?.toInt() ??
          (json['germs_balance'] as num?)?.toInt() ??
          0,
    );
  }

  /// UUID identifier
  final String id;

  /// Phone number (primary identifier)
  final String phone;

  /// Email address (optional)
  final String? email;

  /// Display name
  final String displayName;

  /// First name
  final String? firstName;

  /// Last name
  final String? lastName;

  /// Profile photo URL
  final String? photoUrl;

  /// User's bio/description
  final String? bio;

  /// ISO 3166-1 alpha-2 country code for the user's operating area
  final String countryCode;

  /// City or municipality for the user's operating area
  final String city;

  /// Role: MENTOR, SECTOR_CHIEF, ADMIN_HQ, SUPER_ADMIN
  final UserRole role;

  /// Date of birth
  final DateTime? dateOfBirth;

  /// Account creation timestamp
  final DateTime createdAt;

  /// Last updated timestamp
  final DateTime updatedAt;

  /// Whether profile setup is complete
  final bool profileComplete;

  /// Whether the account is banned
  final bool isBanned;

  /// True after the post-OTP password has been saved.
  final bool passwordIsSet;

  /// True after the settings PIN that guards password changes exists.
  final bool passwordPinSet;

  /// Germs balance from the signed-in profile.
  final int germsBalance;

  /// Converts user to JSON map
  Map<String, dynamic> toJson() => {
    'id': id,
    'phone': phone,
    'email': email,
    'displayName': displayName,
    'firstName': firstName,
    'lastName': lastName,
    'photoUrl': photoUrl,
    'bio': bio,
    'countryCode': countryCode,
    'city': city,
    'role': role.value,
    'dateOfBirth': dateOfBirth?.toIso8601String(),
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'profileComplete': profileComplete,
    'isBanned': isBanned,
  };

  /// Creates a copy with optional overrides
  UserModel copyWith({
    String? id,
    String? phone,
    String? email,
    String? displayName,
    String? firstName,
    String? lastName,
    String? photoUrl,
    String? bio,
    String? countryCode,
    String? city,
    UserRole? role,
    DateTime? dateOfBirth,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? profileComplete,
    bool? isBanned,
  }) => UserModel(
    id: id ?? this.id,
    phone: phone ?? this.phone,
    email: email ?? this.email,
    displayName: displayName ?? this.displayName,
    firstName: firstName ?? this.firstName,
    lastName: lastName ?? this.lastName,
    photoUrl: photoUrl ?? this.photoUrl,
    bio: bio ?? this.bio,
    countryCode: countryCode ?? this.countryCode,
    city: city ?? this.city,
    role: role ?? this.role,
    dateOfBirth: dateOfBirth ?? this.dateOfBirth,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    profileComplete: profileComplete ?? this.profileComplete,
    isBanned: isBanned ?? this.isBanned,
  );

  /// Get full name
  String get fullName {
    if (firstName != null && lastName != null) {
      return '$firstName $lastName';
    }
    return displayName;
  }

  /// Check if user is a mentor
  bool get isMentor => role == UserRole.mentor;

  /// Check if user is a mentee
  bool get isMentee => role == UserRole.mentee;

  /// Check if user is a sector chief
  bool get isSectorChief => role == UserRole.sectorChief;

  /// Check if user has admin privileges (ADMIN_HQ or SUPER_ADMIN)
  bool get isAdmin => role == UserRole.adminHq || role == UserRole.superAdmin;

  /// Check if user can access mentor field-work features
  bool get hasMentorWorkspaceAccess => isMentor || hasSupervisorAccess;

  /// Check if user has sector-chief-level privileges or higher
  bool get hasSupervisorAccess => role == UserRole.sectorChief || isAdmin;

  /// True when [phone] is a real number, not the email-only `em_` placeholder.
  bool get hasRealPhone => UserModel._looksLikeRealPhone(phone);

  /// True when an email address is actually stored.
  bool get hasRealEmail {
    final value = email?.trim() ?? '';
    return value.contains('@');
  }

  static bool _looksLikeRealPhone(String phone) {
    final value = phone.trim();
    return value.isNotEmpty && !value.toLowerCase().startsWith('em_');
  }

  @override
  String toString() =>
      'UserModel(id: $id, phone: $phone, displayName: $displayName, role: ${role.value})';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

/// User role enumeration — matches backend ROLE_CHOICES
enum UserRole {
  mentee('MENTEE'),
  mentor('MENTOR'),
  sectorChief('SECTOR_CHIEF'),
  regionalDirector('REGIONAL_DIRECTOR'),
  adminHq('ADMIN_HQ'),
  superAdmin('SUPER_ADMIN');

  const UserRole(this.value);

  final String value;

  /// Translation key for the display-friendly role label.
  String get labelKey {
    switch (this) {
      case UserRole.mentee:
        return 'auth.role_mentee';
      case UserRole.mentor:
        return 'auth.role_mentor';
      case UserRole.sectorChief:
        return 'auth.role_sector_chief';
      case UserRole.regionalDirector:
        return 'auth.role_regional_director';
      case UserRole.adminHq:
        return 'auth.role_admin_hq';
      case UserRole.superAdmin:
        return 'auth.role_super_admin';
    }
  }

  /// Display-friendly label
  String get label => tr(labelKey);

  static UserRole fromString(String value) => UserRole.values.firstWhere(
    (role) => role.value == value,
    orElse: () => UserRole.mentee,
  );
}
