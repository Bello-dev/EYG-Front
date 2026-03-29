/// Mentee Model
///
/// Matches the Django backend `/mentors/mentees/` response.
/// A mentee is a young girl being mentored.
class MenteeModel {
  /// UUID
  final String id;

  /// Mentee's full name
  final String fullName;

  /// Age of the mentee
  final int? age;

  /// School status: ENROLLED, DROPPED_OUT, NEVER_ENROLLED
  final SchoolStatus schoolStatus;

  /// Name of school (if enrolled)
  final String? schoolName;

  /// Current grade/class
  final String? grade;

  /// Additional notes from the mentor
  final String? notes;

  /// Phone number of the mentee
  final String? phone;

  /// Email of the mentee
  final String? email;

  /// ID of the assigned mentor
  final String mentorId;

  /// When the mentee was added
  final DateTime createdAt;

  /// Last update
  final DateTime updatedAt;

  const MenteeModel({
    required this.id,
    required this.fullName,
    this.age,
    required this.schoolStatus,
    this.schoolName,
    this.grade,
    this.notes,
    this.phone,
    this.email,
    required this.mentorId,
    required this.createdAt,
    required this.updatedAt,
  });

  factory MenteeModel.fromJson(Map<String, dynamic> json) {
    return MenteeModel(
      id: json['id'] as String,
      fullName: json['fullName'] as String,
      age: json['age'] as int?,
      schoolStatus: SchoolStatus.fromString(
        json['schoolStatus'] as String? ?? 'ENROLLED',
      ),
      schoolName: json['schoolName'] as String?,
      grade: json['grade'] as String?,
      notes: json['notes'] as String?,
      phone: json['phone'] as String?,
      email: json['email'] as String?,
      mentorId:
          json['mentorId'] as String? ?? (json['mentor'] as String? ?? ''),
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'fullName': fullName,
    'age': age,
    'schoolStatus': schoolStatus.value,
    'schoolName': schoolName,
    'grade': grade,
    'notes': notes,
    'phone': phone,
    'email': email,
    'mentorId': mentorId,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  MenteeModel copyWith({
    String? fullName,
    int? age,
    SchoolStatus? schoolStatus,
    String? schoolName,
    String? grade,
    String? notes,
    String? phone,
    String? email,
  }) {
    return MenteeModel(
      id: id,
      fullName: fullName ?? this.fullName,
      age: age ?? this.age,
      schoolStatus: schoolStatus ?? this.schoolStatus,
      schoolName: schoolName ?? this.schoolName,
      grade: grade ?? this.grade,
      notes: notes ?? this.notes,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      mentorId: mentorId,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }

  @override
  String toString() => 'MenteeModel(id: $id, fullName: $fullName)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is MenteeModel && other.id == id);

  @override
  int get hashCode => id.hashCode;
}

/// School enrollment status — matches backend SCHOOL_STATUS_CHOICES
enum SchoolStatus {
  enrolled('ENROLLED'),
  droppedOut('DROPPED_OUT'),
  neverEnrolled('NEVER_ENROLLED');

  final String value;
  const SchoolStatus(this.value);

  String get label {
    switch (this) {
      case SchoolStatus.enrolled:
        return 'Enrolled';
      case SchoolStatus.droppedOut:
        return 'Dropped Out';
      case SchoolStatus.neverEnrolled:
        return 'Never Enrolled';
    }
  }

  static SchoolStatus fromString(String value) {
    return SchoolStatus.values.firstWhere(
      (s) => s.value == value,
      orElse: () => SchoolStatus.enrolled,
    );
  }
}
