/// User Model
///
/// Matches the Django backend `/auth/me/` response format.
/// All JSON keys are camelCase from the backend.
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
    required this.role,
    this.dateOfBirth,
    required this.createdAt,
    required this.updatedAt,
    this.profileComplete = false,
    this.isBanned = false,
  });

  /// Creates an empty user model (for initial state)
  factory UserModel.empty() {
    return UserModel(
      id: '',
      phone: '',
      displayName: '',
      role: UserRole.mentee,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  /// Creates a user from backend JSON (camelCase keys)
  factory UserModel.fromJson(Map<String, dynamic> json) {
    final phone = (json['phone_number'] ?? json['phone'] ?? '') as String;
    final displayName =
      (json['display_name'] ?? json['displayName'] ?? '') as String;
    final firstName = (json['first_name'] ?? json['firstName']) as String?;
    final lastName = (json['last_name'] ?? json['lastName']) as String?;
    final photoUrl = (json['photo_url'] ?? json['photoUrl']) as String?;
    final profileComplete =
      (json['profile_complete'] ?? json['profileComplete'] ?? false) as bool;
    final isBanned = (json['is_banned'] ?? json['isBanned'] ?? false) as bool;
    final createdAtRaw =
      (json['created_at'] ?? json['createdAt']) as String?;
    final updatedAtRaw =
      (json['updated_at'] ?? json['updatedAt']) as String?;

    return UserModel(
      id: json['id'] as String,
      phone: phone,
      email: json['email'] as String?,
      displayName: displayName,
      firstName: firstName,
      lastName: lastName,
      photoUrl: photoUrl,
      bio: json['bio'] as String?,
      role: UserRole.fromString(json['role'] as String? ?? 'MENTOR'),
      dateOfBirth: json['dateOfBirth'] != null
          ? DateTime.parse(json['dateOfBirth'] as String)
          : null,
      createdAt: createdAtRaw != null
        ? DateTime.parse(createdAtRaw)
          : DateTime.now(),
      updatedAt: updatedAtRaw != null
        ? DateTime.parse(updatedAtRaw)
          : DateTime.now(),
      profileComplete: profileComplete,
      isBanned: isBanned,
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

  /// Check if user is a sector chief
  bool get isSectorChief => role == UserRole.sectorChief;

  /// Check if user has admin privileges (ADMIN_HQ or SUPER_ADMIN)
  bool get isAdmin =>
      role == UserRole.adminHq || role == UserRole.superAdmin;

  /// Check if user has sector-chief-level privileges or higher
  bool get hasSupervisorAccess =>
      role == UserRole.sectorChief || isAdmin;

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
  adminHq('ADMIN_HQ'),
  superAdmin('SUPER_ADMIN');

  final String value;

  const UserRole(this.value);

  /// Display-friendly label
  String get label {
    switch (this) {
      case UserRole.mentee:
        return 'Mentee';
      case UserRole.mentor:
        return 'Mentor';
      case UserRole.sectorChief:
        return 'Sector Chief';
      case UserRole.adminHq:
        return 'Admin HQ';
      case UserRole.superAdmin:
        return 'Super Admin';
    }
  }

  static UserRole fromString(String value) => UserRole.values.firstWhere(
      (role) => role.value == value,
      orElse: () => UserRole.mentee,
    );
}
