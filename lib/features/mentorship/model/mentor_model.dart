import '../../auth/model/user_model.dart';

/// Mentor Model
///
/// Extends UserModel with mentor-specific fields.
class MentorModel {
  /// Creates a mentor model
  const MentorModel({
    required this.user,
    this.expertise = const [],
    this.yearsOfExperience = 0,
    this.qualifications = const [],
    this.hourlyRate,
    this.isAvailable = true,
    this.maxMentees = 5,
    this.currentMentees = 0,
    this.rating = 0.0,
    this.reviewCount = 0,
    this.sessionsCompleted = 0,
    this.availability,
    this.languages = const ['English'],
    this.tagline,
  });

  /// Creates from JSON
  factory MentorModel.fromJson(Map<String, dynamic> json) => MentorModel(
    user: UserModel.fromJson(json['user'] as Map<String, dynamic>),
    expertise:
        (json['expertise'] as List<dynamic>?)
            ?.map((e) => e as String)
            .toList() ??
        [],
    yearsOfExperience: json['yearsOfExperience'] as int? ?? 0,
    qualifications:
        (json['qualifications'] as List<dynamic>?)
            ?.map((e) => e as String)
            .toList() ??
        [],
    hourlyRate: (json['hourlyRate'] as num?)?.toDouble(),
    isAvailable: json['isAvailable'] as bool? ?? true,
    maxMentees: json['maxMentees'] as int? ?? 5,
    currentMentees: json['currentMentees'] as int? ?? 0,
    rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
    reviewCount: json['reviewCount'] as int? ?? 0,
    sessionsCompleted: json['sessionsCompleted'] as int? ?? 0,
    languages:
        (json['languages'] as List<dynamic>?)
            ?.map((e) => e as String)
            .toList() ??
        ['English'],
    tagline: json['tagline'] as String?,
  );

  /// User base data
  final UserModel user;

  /// Mentor's expertise areas
  final List<String> expertise;

  /// Years of experience
  final int yearsOfExperience;

  /// Mentor's qualifications
  final List<String> qualifications;

  /// Hourly rate for sessions (if applicable)
  final double? hourlyRate;

  /// Whether mentor is available for new mentees
  final bool isAvailable;

  /// Maximum number of mentees
  final int maxMentees;

  /// Current number of mentees
  final int currentMentees;

  /// Average rating (1-5)
  final double rating;

  /// Total number of reviews
  final int reviewCount;

  /// Total sessions completed
  final int sessionsCompleted;

  /// Mentor's availability schedule
  final Map<String, List<String>>? availability;

  /// Languages spoken
  final List<String> languages;

  /// Short tagline
  final String? tagline;

  /// Converts to JSON
  Map<String, dynamic> toJson() => {
    'user': user.toJson(),
    'expertise': expertise,
    'yearsOfExperience': yearsOfExperience,
    'qualifications': qualifications,
    'hourlyRate': hourlyRate,
    'isAvailable': isAvailable,
    'maxMentees': maxMentees,
    'currentMentees': currentMentees,
    'rating': rating,
    'reviewCount': reviewCount,
    'sessionsCompleted': sessionsCompleted,
    'languages': languages,
    'tagline': tagline,
  };

  /// Check if mentor can accept more mentees
  bool get canAcceptMentees => isAvailable && currentMentees < maxMentees;

  /// Get available mentee slots
  int get availableSlots => maxMentees - currentMentees;

  /// Creates a copy with optional overrides
  MentorModel copyWith({
    UserModel? user,
    List<String>? expertise,
    int? yearsOfExperience,
    List<String>? qualifications,
    double? hourlyRate,
    bool? isAvailable,
    int? maxMentees,
    int? currentMentees,
    double? rating,
    int? reviewCount,
    int? sessionsCompleted,
    Map<String, List<String>>? availability,
    List<String>? languages,
    String? tagline,
  }) => MentorModel(
    user: user ?? this.user,
    expertise: expertise ?? this.expertise,
    yearsOfExperience: yearsOfExperience ?? this.yearsOfExperience,
    qualifications: qualifications ?? this.qualifications,
    hourlyRate: hourlyRate ?? this.hourlyRate,
    isAvailable: isAvailable ?? this.isAvailable,
    maxMentees: maxMentees ?? this.maxMentees,
    currentMentees: currentMentees ?? this.currentMentees,
    rating: rating ?? this.rating,
    reviewCount: reviewCount ?? this.reviewCount,
    sessionsCompleted: sessionsCompleted ?? this.sessionsCompleted,
    availability: availability ?? this.availability,
    languages: languages ?? this.languages,
    tagline: tagline ?? this.tagline,
  );

  @override
  String toString() =>
      'MentorModel(user: ${user.displayName}, rating: $rating)';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MentorModel && other.user.id == user.id;
  }

  @override
  int get hashCode => user.id.hashCode;
}
