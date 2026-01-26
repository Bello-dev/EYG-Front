/// Goal Model
///
/// Represents a goal set by a mentee.
class GoalModel {
  /// Unique identifier
  final String id;

  /// Owner user ID
  final String userId;

  /// Goal title
  final String title;

  /// Goal description
  final String? description;

  /// Goal category
  final GoalCategory category;

  /// Target date
  final DateTime? targetDate;

  /// Goal status
  final GoalStatus status;

  /// Progress percentage (0-100)
  final int progress;

  /// Priority level
  final GoalPriority priority;

  /// Milestones/sub-goals
  final List<MilestoneModel> milestones;

  /// Created timestamp
  final DateTime createdAt;

  /// Last updated timestamp
  final DateTime updatedAt;

  /// Completed timestamp
  final DateTime? completedAt;

  const GoalModel({
    required this.id,
    required this.userId,
    required this.title,
    this.description,
    this.category = GoalCategory.personal,
    this.targetDate,
    this.status = GoalStatus.active,
    this.progress = 0,
    this.priority = GoalPriority.medium,
    this.milestones = const [],
    required this.createdAt,
    required this.updatedAt,
    this.completedAt,
  });

  factory GoalModel.fromJson(Map<String, dynamic> json) {
    return GoalModel(
      id: json['id'] as String,
      userId: json['userId'] as String,
      title: json['title'] as String,
      description: json['description'] as String?,
      category: GoalCategory.fromString(json['category'] as String? ?? 'personal'),
      targetDate: json['targetDate'] != null
          ? DateTime.parse(json['targetDate'] as String)
          : null,
      status: GoalStatus.fromString(json['status'] as String? ?? 'active'),
      progress: json['progress'] as int? ?? 0,
      priority: GoalPriority.fromString(json['priority'] as String? ?? 'medium'),
      milestones: (json['milestones'] as List<dynamic>?)
              ?.map((m) => MilestoneModel.fromJson(m as Map<String, dynamic>))
              .toList() ??
          [],
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      completedAt: json['completedAt'] != null
          ? DateTime.parse(json['completedAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'description': description,
      'category': category.value,
      'targetDate': targetDate?.toIso8601String(),
      'status': status.value,
      'progress': progress,
      'priority': priority.value,
      'milestones': milestones.map((m) => m.toJson()).toList(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'completedAt': completedAt?.toIso8601String(),
    };
  }

  bool get isCompleted => status == GoalStatus.completed;
  bool get isOverdue =>
      targetDate != null &&
      targetDate!.isBefore(DateTime.now()) &&
      !isCompleted;

  GoalModel copyWith({
    String? id,
    String? userId,
    String? title,
    String? description,
    GoalCategory? category,
    DateTime? targetDate,
    GoalStatus? status,
    int? progress,
    GoalPriority? priority,
    List<MilestoneModel>? milestones,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? completedAt,
  }) {
    return GoalModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      targetDate: targetDate ?? this.targetDate,
      status: status ?? this.status,
      progress: progress ?? this.progress,
      priority: priority ?? this.priority,
      milestones: milestones ?? this.milestones,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      completedAt: completedAt ?? this.completedAt,
    );
  }
}

/// Milestone model for goal sub-tasks
class MilestoneModel {
  final String id;
  final String title;
  final bool isCompleted;
  final DateTime? completedAt;

  const MilestoneModel({
    required this.id,
    required this.title,
    this.isCompleted = false,
    this.completedAt,
  });

  factory MilestoneModel.fromJson(Map<String, dynamic> json) {
    return MilestoneModel(
      id: json['id'] as String,
      title: json['title'] as String,
      isCompleted: json['isCompleted'] as bool? ?? false,
      completedAt: json['completedAt'] != null
          ? DateTime.parse(json['completedAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'isCompleted': isCompleted,
      'completedAt': completedAt?.toIso8601String(),
    };
  }
}

enum GoalCategory {
  academic('academic'),
  leadership('leadership'),
  personal('personal'),
  career('career'),
  health('health');

  final String value;
  const GoalCategory(this.value);

  static GoalCategory fromString(String value) {
    return GoalCategory.values.firstWhere(
      (c) => c.value == value,
      orElse: () => GoalCategory.personal,
    );
  }
}

enum GoalStatus {
  active('active'),
  completed('completed'),
  paused('paused'),
  cancelled('cancelled');

  final String value;
  const GoalStatus(this.value);

  static GoalStatus fromString(String value) {
    return GoalStatus.values.firstWhere(
      (s) => s.value == value,
      orElse: () => GoalStatus.active,
    );
  }
}

enum GoalPriority {
  low('low'),
  medium('medium'),
  high('high');

  final String value;
  const GoalPriority(this.value);

  static GoalPriority fromString(String value) {
    return GoalPriority.values.firstWhere(
      (p) => p.value == value,
      orElse: () => GoalPriority.medium,
    );
  }
}
