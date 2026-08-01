/// Supervision Link Model
///
/// Represents a mentor → parent_mentor supervision relationship.
/// Created by SECTOR_CHIEF+ via POST /mentors/links/create/
class SupervisionLinkModel {
  const SupervisionLinkModel({
    required this.id,
    required this.mentorId,
    required this.parentMentorId,
    this.mentorName,
    this.parentMentorName,
    required this.createdAt,
  });

  factory SupervisionLinkModel.fromJson(Map<String, dynamic> json) =>
      SupervisionLinkModel(
        id: json['id'] as String,
        mentorId:
            json['mentor'] as String? ?? json['mentorId'] as String? ?? '',
        parentMentorId:
            json['parentMentor'] as String? ??
            json['parentMentorId'] as String? ??
            '',
        mentorName: json['mentorName'] as String?,
        parentMentorName: json['parentMentorName'] as String?,
        createdAt: json['createdAt'] != null
            ? DateTime.parse(json['createdAt'] as String)
            : DateTime.now(),
      );

  /// UUID
  final String id;

  /// The supervised mentor's UUID
  final String mentorId;

  /// The supervising mentor's UUID (parent/sector chief)
  final String parentMentorId;

  /// Display name of the supervised mentor
  final String? mentorName;

  /// Display name of the supervising mentor
  final String? parentMentorName;

  /// When the link was created
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'mentor': mentorId,
    'parentMentor': parentMentorId,
    'mentorName': mentorName,
    'parentMentorName': parentMentorName,
    'createdAt': createdAt.toIso8601String(),
  };

  @override
  String toString() =>
      'SupervisionLink(mentor: $mentorId → parent: $parentMentorId)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SupervisionLinkModel && other.id == id);

  @override
  int get hashCode => id.hashCode;
}
