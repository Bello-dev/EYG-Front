/// User Model
///
/// Plain data class representing a user in the system.
class UserModel {
  /// Unique user identifier
  final String id;

  /// User's email address
  final String email;

  /// User's display name
  final String displayName;

  /// User's first name
  final String? firstName;

  /// User's last name
  final String? lastName;

  /// Profile photo URL
  final String? photoUrl;

  /// User's bio/description
  final String? bio;

  /// User type (mentor, mentee, admin)
  final UserType userType;

  /// Phone number
  final String? phoneNumber;

  /// Date of birth
  final DateTime? dateOfBirth;

  /// Account creation timestamp
  final DateTime createdAt;

  /// Last updated timestamp
  final DateTime updatedAt;

  /// Whether email is verified
  final bool emailVerified;

  /// Whether profile is complete
  final bool profileComplete;

  /// User's interests/tags
  final List<String> interests;

  /// Creates a user model
  const UserModel({
    required this.id,
    required this.email,
    required this.displayName,
    this.firstName,
    this.lastName,
    this.photoUrl,
    this.bio,
    required this.userType,
    this.phoneNumber,
    this.dateOfBirth,
    required this.createdAt,
    required this.updatedAt,
    this.emailVerified = false,
    this.profileComplete = false,
    this.interests = const [],
  });

  /// Creates an empty user model
  factory UserModel.empty() {
    return UserModel(
      id: '',
      email: '',
      displayName: '',
      userType: UserType.mentee,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  /// Creates a user from JSON map
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      email: json['email'] as String,
      displayName: json['displayName'] as String,
      firstName: json['firstName'] as String?,
      lastName: json['lastName'] as String?,
      photoUrl: json['photoUrl'] as String?,
      bio: json['bio'] as String?,
      userType: UserType.fromString(json['userType'] as String),
      phoneNumber: json['phoneNumber'] as String?,
      dateOfBirth: json['dateOfBirth'] != null
          ? DateTime.parse(json['dateOfBirth'] as String)
          : null,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      emailVerified: json['emailVerified'] as bool? ?? false,
      profileComplete: json['profileComplete'] as bool? ?? false,
      interests: (json['interests'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
    );
  }

  /// Converts user to JSON map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'displayName': displayName,
      'firstName': firstName,
      'lastName': lastName,
      'photoUrl': photoUrl,
      'bio': bio,
      'userType': userType.value,
      'phoneNumber': phoneNumber,
      'dateOfBirth': dateOfBirth?.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'emailVerified': emailVerified,
      'profileComplete': profileComplete,
      'interests': interests,
    };
  }

  /// Creates a copy with optional overrides
  UserModel copyWith({
    String? id,
    String? email,
    String? displayName,
    String? firstName,
    String? lastName,
    String? photoUrl,
    String? bio,
    UserType? userType,
    String? phoneNumber,
    DateTime? dateOfBirth,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? emailVerified,
    bool? profileComplete,
    List<String>? interests,
  }) {
    return UserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      photoUrl: photoUrl ?? this.photoUrl,
      bio: bio ?? this.bio,
      userType: userType ?? this.userType,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      emailVerified: emailVerified ?? this.emailVerified,
      profileComplete: profileComplete ?? this.profileComplete,
      interests: interests ?? this.interests,
    );
  }

  /// Get full name
  String get fullName {
    if (firstName != null && lastName != null) {
      return '$firstName $lastName';
    }
    return displayName;
  }

  /// Check if user is a mentor
  bool get isMentor => userType == UserType.mentor;

  /// Check if user is a mentee
  bool get isMentee => userType == UserType.mentee;

  @override
  String toString() => 'UserModel(id: $id, email: $email, displayName: $displayName)';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

/// User type enumeration
enum UserType {
  mentor('mentor'),
  mentee('mentee'),
  admin('admin');

  final String value;

  const UserType(this.value);

  static UserType fromString(String value) {
    return UserType.values.firstWhere(
      (type) => type.value == value,
      orElse: () => UserType.mentee,
    );
  }
}
