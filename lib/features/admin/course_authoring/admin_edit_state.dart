import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AdminEditPhase { preview, editing, dirty }

class AdminEditEntityState {
  const AdminEditEntityState({
    this.phase = AdminEditPhase.preview,
    this.draft,
  });

  final AdminEditPhase phase;
  final Object? draft;

  AdminEditEntityState copyWith({AdminEditPhase? phase, Object? draft}) =>
      AdminEditEntityState(
        phase: phase ?? this.phase,
        draft: draft ?? this.draft,
      );
}

class AdminCourseEditState {
  const AdminCourseEditState({this.entities = const {}});

  final Map<String, AdminEditEntityState> entities;

  AdminEditPhase phaseFor(String key) =>
      entities[key]?.phase ?? AdminEditPhase.preview;

  bool isDirty(String key) => phaseFor(key) == AdminEditPhase.dirty;

  bool isEditing(String key) => phaseFor(key) == AdminEditPhase.editing;

  Object? draftFor(String key) => entities[key]?.draft;

  AdminCourseEditState copyWith({Map<String, AdminEditEntityState>? entities}) =>
      AdminCourseEditState(entities: entities ?? this.entities);
}

class AdminCourseEditNotifier extends StateNotifier<AdminCourseEditState> {
  AdminCourseEditNotifier() : super(const AdminCourseEditState());

  void startEditing(String key) {
    final next = Map<String, AdminEditEntityState>.from(state.entities);
    next[key] = (next[key] ?? const AdminEditEntityState()).copyWith(
      phase: AdminEditPhase.editing,
    );
    state = state.copyWith(entities: next);
  }

  void finishEditing(String key, Object draft) {
    final next = Map<String, AdminEditEntityState>.from(state.entities);
    next[key] = AdminEditEntityState(
      phase: AdminEditPhase.dirty,
      draft: draft,
    );
    state = state.copyWith(entities: next);
  }

  void clearEntity(String key) {
    final next = Map<String, AdminEditEntityState>.from(state.entities);
    next.remove(key);
    state = state.copyWith(entities: next);
  }

  void resetAll() => state = const AdminCourseEditState();
}

final adminCourseEditProvider = StateNotifierProvider.autoDispose
    .family<AdminCourseEditNotifier, AdminCourseEditState, String>(
      (ref, courseId) => AdminCourseEditNotifier(),
    );

const adminCourseEntityKey = 'course';
String adminSectionEntityKey(String sectionId) => 'section:$sectionId';
String adminModuleEntityKey(String moduleId) => 'module:$moduleId';
String adminSectionQuizEntityKey(String sectionId) => 'quiz:section:$sectionId';
const adminFinalQuizEntityKey = 'quiz:final';
