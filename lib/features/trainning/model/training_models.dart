import 'package:flutter/material.dart';

/// Module completion status
enum ModuleStatus {
  completed,
  inProgress,
  notStarted,
  locked;

  /// Human-readable label
  String get label {
    switch (this) {
      case ModuleStatus.completed:
        return 'COMPLETED';
      case ModuleStatus.inProgress:
        return 'IN PROGRESS';
      case ModuleStatus.notStarted:
        return 'NOT STARTED';
      case ModuleStatus.locked:
        return 'LOCKED';
    }
  }

  /// Whether the module can be tapped / opened
  bool get isAccessible => this != ModuleStatus.locked;
}

/// A single training module.
class TrainingModule {
  final String id;
  final IconData icon;
  final Color iconBgColor;
  final Color iconColor;
  final String title;
  final String description;
  final ModuleStatus status;
  final double? progress;
  final int? lessonCurrent;
  final int? lessonTotal;
  final bool isDownloaded;

  const TrainingModule({
    required this.id,
    required this.icon,
    required this.iconBgColor,
    required this.iconColor,
    required this.title,
    required this.description,
    required this.status,
    this.progress,
    this.lessonCurrent,
    this.lessonTotal,
    this.isDownloaded = false,
  });

  TrainingModule copyWith({
    String? id,
    IconData? icon,
    Color? iconBgColor,
    Color? iconColor,
    String? title,
    String? description,
    ModuleStatus? status,
    double? progress,
    int? lessonCurrent,
    int? lessonTotal,
    bool? isDownloaded,
  }) {
    return TrainingModule(
      id: id ?? this.id,
      icon: icon ?? this.icon,
      iconBgColor: iconBgColor ?? this.iconBgColor,
      iconColor: iconColor ?? this.iconColor,
      title: title ?? this.title,
      description: description ?? this.description,
      status: status ?? this.status,
      progress: progress ?? this.progress,
      lessonCurrent: lessonCurrent ?? this.lessonCurrent,
      lessonTotal: lessonTotal ?? this.lessonTotal,
      isDownloaded: isDownloaded ?? this.isDownloaded,
    );
  }

  /// Percentage text for display (e.g. "60%")
  String get progressText =>
      '${((progress ?? 0) * 100).toInt()}%';

  /// Lesson progress text (e.g. "Lesson 3/5")
  String get lessonProgressText =>
      'Lesson ${lessonCurrent ?? 0}/${lessonTotal ?? 0}';

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is TrainingModule && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'TrainingModule(id: $id, title: $title, status: $status)';
}

/// The user's current / active course card data.
class CurrentCourse {
  final String id;
  final String title;
  final String lessonTitle;
  final double progress;
  final String? moduleId;

  const CurrentCourse({
    required this.id,
    required this.title,
    required this.lessonTitle,
    required this.progress,
    this.moduleId,
  });

  CurrentCourse copyWith({
    String? id,
    String? title,
    String? lessonTitle,
    double? progress,
    String? moduleId,
  }) {
    return CurrentCourse(
      id: id ?? this.id,
      title: title ?? this.title,
      lessonTitle: lessonTitle ?? this.lessonTitle,
      progress: progress ?? this.progress,
      moduleId: moduleId ?? this.moduleId,
    );
  }

  /// Percentage text for display (e.g. "60%")
  String get progressText => '${(progress * 100).toInt()}%';

  @override
  String toString() =>
      'CurrentCourse(id: $id, title: $title, progress: $progress)';
}

/// Available filter options for the module list.
enum ModuleFilter {
  all('All Modules'),
  inProgress('In Progress'),
  downloaded('Downloaded');

  final String label;
  const ModuleFilter(this.label);
}
/// Training screen state enumeration.
enum TrainingState {
  initial,
  loading,
  loaded,
  error,
}