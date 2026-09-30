import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/service_locator.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/network/api_exceptions.dart';
import '../../../features/mentees/model/mentee_model.dart';
import '../model/supervision_link_model.dart';

/// Mentorship State
class MentorshipState {
  const MentorshipState({
    this.isLoading = false,
    this.errorMessage,
    this.mentees = const [],
    this.supervisionLinks = const [],
    this.selectedMentee,
    this.searchQuery = '',
  });
  final bool isLoading;
  final String? errorMessage;
  final List<MenteeModel> mentees;
  final List<SupervisionLinkModel> supervisionLinks;
  final MenteeModel? selectedMentee;
  final String searchQuery;

  /// Get filtered mentees based on search
  List<MenteeModel> get filteredMentees {
    if (searchQuery.isEmpty) return mentees;
    final query = searchQuery.toLowerCase();
    return mentees
        .where(
          (m) =>
              m.fullName.toLowerCase().contains(query) ||
              (m.schoolName?.toLowerCase().contains(query) ?? false),
        )
        .toList();
  }

  MentorshipState copyWith({
    bool? isLoading,
    String? errorMessage,
    List<MenteeModel>? mentees,
    List<SupervisionLinkModel>? supervisionLinks,
    MenteeModel? selectedMentee,
    String? searchQuery,
  }) => MentorshipState(
    isLoading: isLoading ?? this.isLoading,
    errorMessage: errorMessage,
    mentees: mentees ?? this.mentees,
    supervisionLinks: supervisionLinks ?? this.supervisionLinks,
    selectedMentee: selectedMentee ?? this.selectedMentee,
    searchQuery: searchQuery ?? this.searchQuery,
  );
}

/// Mentorship Notifier
class MentorshipNotifier extends StateNotifier<MentorshipState> {
  MentorshipNotifier(this._ref) : super(const MentorshipState());
  final Ref _ref;

  String _friendlyError(Object error, {String? fallback}) {
    if (error is ValidationException) {
      return error.allErrors;
    }
    if (error is ApiException) {
      return error.message;
    }
    if (error is DioException) {
      final apiError = error.error;
      if (apiError is ValidationException) {
        return apiError.allErrors;
      }
      if (apiError is ApiException) {
        return apiError.message;
      }
      return error.message ?? (fallback ?? tr('common.network_error'));
    }
    return fallback ?? error.toString();
  }

  // Search
  void setSearchQuery(String query) =>
      state = state.copyWith(searchQuery: query);

  void clearSearch() => state = state.copyWith(searchQuery: '');

  /// Load my mentees from GET /mentors/mentees/
  Future<void> loadMentees() async {
    state = state.copyWith(isLoading: true);

    try {
      final repo = _ref.read(mentorRepositoryProvider);
      final result = await repo.getMentees();
      state = state.copyWith(mentees: result.items, isLoading: false);
    } on DioException catch (e) {
      final msg = _friendlyError(e, fallback: tr('common.network_error'));
      AppLogger.e('Failed to load mentees', e);
      state = state.copyWith(errorMessage: msg, isLoading: false);
    } on ApiException catch (e) {
      AppLogger.e('Failed to load mentees', e);
      state = state.copyWith(errorMessage: _friendlyError(e), isLoading: false);
    } catch (e) {
      AppLogger.e('Failed to load mentees', e);
      state = state.copyWith(errorMessage: e.toString(), isLoading: false);
    }
  }

  /// Add a new mentee
  Future<bool> addMentee({
    required String fullName,
    int? age,
    String? phone,
    String? email,
    required String schoolStatus,
    String? schoolName,
    String? grade,
    String? notes,
  }) async {
    state = state.copyWith(isLoading: true);

    try {
      final repo = _ref.read(mentorRepositoryProvider);
      await repo.addMentee(
        fullName: fullName,
        age: age,
        phone: phone,
        email: email,
        schoolStatus: schoolStatus,
        schoolName: schoolName,
        grade: grade,
        notes: notes,
      );
      await loadMentees();
      return true;
    } on DioException catch (e) {
      final msg = _friendlyError(e, fallback: tr('common.network_error'));
      AppLogger.e('Failed to add mentee', e);
      state = state.copyWith(errorMessage: msg, isLoading: false);
      return false;
    } on ApiException catch (e) {
      AppLogger.e('Failed to add mentee', e);
      state = state.copyWith(errorMessage: _friendlyError(e), isLoading: false);
      return false;
    } catch (e) {
      AppLogger.e('Failed to add mentee', e);
      state = state.copyWith(errorMessage: e.toString(), isLoading: false);
      return false;
    }
  }

  /// Select a mentee for detail view
  void selectMentee(MenteeModel mentee) =>
      state = state.copyWith(selectedMentee: mentee);

  /// Update a mentee's information
  Future<bool> updateMentee(String menteeId, Map<String, dynamic> data) async {
    state = state.copyWith(isLoading: true);

    try {
      final repo = _ref.read(mentorRepositoryProvider);
      await repo.updateMentee(menteeId, data);
      await loadMentees();
      return true;
    } on DioException catch (e) {
      final msg = _friendlyError(e, fallback: tr('common.network_error'));
      AppLogger.e('Failed to update mentee', e);
      state = state.copyWith(errorMessage: msg, isLoading: false);
      return false;
    } on ApiException catch (e) {
      AppLogger.e('Failed to update mentee', e);
      state = state.copyWith(errorMessage: _friendlyError(e), isLoading: false);
      return false;
    } catch (e) {
      AppLogger.e('Failed to update mentee', e);
      state = state.copyWith(errorMessage: e.toString(), isLoading: false);
      return false;
    }
  }

  /// Load supervision links
  Future<void> loadSupervisionLinks() async {
    try {
      final repo = _ref.read(mentorRepositoryProvider);
      final links = await repo.getSupervisionLinks();
      state = state.copyWith(supervisionLinks: links);
    } on DioException catch (e) {
      AppLogger.e('Failed to load supervision links', e);
    } on ApiException catch (e) {
      AppLogger.e('Failed to load supervision links', e);
    } catch (e) {
      AppLogger.e('Failed to load supervision links', e);
    }
  }
}

/// Mentorship provider
final mentorshipProvider =
    StateNotifierProvider<MentorshipNotifier, MentorshipState>(
      MentorshipNotifier.new,
    );
