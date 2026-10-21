/// Mentee Model
///
/// Matches the Django backend `/mentors/mentees/` response.
/// A mentee is a young girl being mentored.
library;

import 'package:easy_localization/easy_localization.dart';

/// Inclusive age stored for a mentee. Empty input is allowed.
const int menteeMinAge = 1;
const int menteeMaxAge = 120;

/// Returns a translation error when [raw] is not a real age in range.
String? validateMenteeAgeInput(String? raw) {
  final text = raw?.trim() ?? '';
  if (text.isEmpty) return null;
  final age = int.tryParse(text);
  if (age == null || age < menteeMinAge || age > menteeMaxAge) {
    return tr('add_mentee.age_invalid');
  }
  return null;
}

class MenteeModel {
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
    this.userId,
    this.isOfflineManaged = false,
    this.isOwn = true,
    this.mentorName,
    this.photoUrl = '',
    required this.mentorId,
    required this.createdAt,
    required this.updatedAt,
  });

  factory MenteeModel.fromJson(Map<String, dynamic> json) {
    final firstName = (json['first_name'] ?? json['firstName'] ?? '')
        .toString();
    final lastName = (json['last_name'] ?? json['lastName'] ?? '').toString();
    final fullName = (json['full_name'] ?? json['fullName'])?.toString();
    final id = (json['id'] ?? '').toString();

    final ageRaw = json['estimated_age'] ?? json['estimatedAge'] ?? json['age'];
    final age = ageRaw is int ? ageRaw : int.tryParse(ageRaw?.toString() ?? '');

    final userIdRaw = json['user_id'] ?? json['userId'];
    final userId = userIdRaw?.toString().trim();

    final offlineRaw = json['is_offline_managed'] ?? json['isOfflineManaged'];
    final isOfflineManaged =
        offlineRaw == true || offlineRaw?.toString().toLowerCase() == 'true';

    return MenteeModel(
      id: id,
      fullName: (fullName != null && fullName.trim().isNotEmpty)
          ? fullName
          : '$firstName $lastName'.trim(),
      age: age,
      schoolStatus: SchoolStatus.fromString(
        (json['school_status'] ?? json['schoolStatus'])?.toString() ??
            'ENROLLED',
      ),
      schoolName: (json['school_name'] ?? json['schoolName'])?.toString(),
      grade: json['grade']?.toString(),
      notes: json['notes']?.toString(),
      phone: (json['personal_phone'] ?? json['personalPhone'] ?? json['phone'])
          ?.toString(),
      email: json['email']?.toString(),
      userId: (userId == null || userId.isEmpty) ? null : userId,
      isOfflineManaged: isOfflineManaged,
      isOwn:
          json['is_own'] == true ||
          json['isOwn'] == true ||
          json['is_own'] == null && json['isOwn'] == null,
      mentorName: (json['mentor_name'] ?? json['mentorName'])?.toString(),
      photoUrl: (json['photo_url'] ?? json['photoUrl'] ?? '').toString(),
      mentorId:
          (json['mentorId'] ??
                  json['mentor'] ??
                  json['primary_mentor'] ??
                  json['primaryMentor'] ??
                  '')
              .toString(),
      createdAt: (json['created_at'] ?? json['createdAt']) != null
          ? DateTime.parse((json['created_at'] ?? json['createdAt']).toString())
          : DateTime.now(),
      updatedAt: (json['updated_at'] ?? json['updatedAt']) != null
          ? DateTime.parse((json['updated_at'] ?? json['updatedAt']).toString())
          : DateTime.now(),
    );
  }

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

  /// Linked LMS user id (offline-managed accounts)
  final String? userId;

  /// True when the linked user is managed offline (no smartphone)
  final bool isOfflineManaged;

  /// True when this girl is the signed-in mentor's own mentee.
  final bool isOwn;

  /// Name of her mentor, when she belongs to someone the chief supervises.
  final String? mentorName;

  /// Profile photo of the linked account, when she has one.
  final String photoUrl;

  /// ID of the assigned mentor
  final String mentorId;

  /// When the mentee was added
  final DateTime createdAt;

  /// Last update
  final DateTime updatedAt;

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
    'userId': userId,
    'isOfflineManaged': isOfflineManaged,
    'isOwn': isOwn,
    'mentorName': mentorName,
    'photoUrl': photoUrl,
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
    String? userId,
    bool? isOfflineManaged,
    bool? isOwn,
    String? mentorName,
    String? photoUrl,
  }) => MenteeModel(
    id: id,
    fullName: fullName ?? this.fullName,
    age: age ?? this.age,
    schoolStatus: schoolStatus ?? this.schoolStatus,
    schoolName: schoolName ?? this.schoolName,
    grade: grade ?? this.grade,
    notes: notes ?? this.notes,
    phone: phone ?? this.phone,
    email: email ?? this.email,
    userId: userId ?? this.userId,
    isOfflineManaged: isOfflineManaged ?? this.isOfflineManaged,
    mentorName: mentorName ?? this.mentorName,
    photoUrl: photoUrl ?? this.photoUrl,
    isOwn: isOwn ?? this.isOwn,
    mentorId: mentorId,
    createdAt: createdAt,
    updatedAt: DateTime.now(),
  );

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
  dropoutRisk('DROPOUT_RISK'),
  droppedOut('DROPPED_OUT'),
  graduated('GRADUATED');

  const SchoolStatus(this.value);

  final String value;

  String get label {
    switch (this) {
      case SchoolStatus.enrolled:
        return tr('mentee.school_status_enrolled');
      case SchoolStatus.dropoutRisk:
        return tr('mentee.school_status_dropout_risk');
      case SchoolStatus.droppedOut:
        return tr('mentee.school_status_dropped_out');
      case SchoolStatus.graduated:
        return tr('mentee.school_status_graduated');
    }
  }

  static SchoolStatus fromString(String value) {
    if (value == 'NEVER_ENROLLED') {
      return SchoolStatus.dropoutRisk;
    }
    return SchoolStatus.values.firstWhere(
      (s) => s.value == value,
      orElse: () => SchoolStatus.enrolled,
    );
  }
}
