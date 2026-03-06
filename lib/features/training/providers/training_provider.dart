import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/service_locator.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/network/api_exceptions.dart';
import '../../../repositories/training_repository.dart';
import '../model/course_model.dart';

/// Training state
class TrainingState {
  final bool isLoading;
  final String? errorMessage;
  final List<CourseModel> courses;
  final CourseModel? selectedCourse;
  final List<CertificateModel> certificates;
  final QuizResult? lastQuizResult;

  const TrainingState({
    this.isLoading = false,
    this.errorMessage,
    this.courses = const [],
    this.selectedCourse,
    this.certificates = const [],
    this.lastQuizResult,
  });

  TrainingState copyWith({
    bool? isLoading,
    String? errorMessage,
    List<CourseModel>? courses,
    CourseModel? selectedCourse,
    List<CertificateModel>? certificates,
    QuizResult? lastQuizResult,
  }) {
    return TrainingState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      courses: courses ?? this.courses,
      selectedCourse: selectedCourse ?? this.selectedCourse,
      certificates: certificates ?? this.certificates,
      lastQuizResult: lastQuizResult ?? this.lastQuizResult,
    );
  }
}

/// Training Notifier
class TrainingNotifier extends StateNotifier<TrainingState> {
  final Ref _ref;

  TrainingNotifier(this._ref) : super(const TrainingState());

  /// Load all published courses
  Future<void> loadCourses() async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final repo = _ref.read(trainingRepositoryProvider);
      final result = await repo.getCourses();
      state = state.copyWith(courses: result.items, isLoading: false);
    } on DioException catch (e) {
      final apiError = e.error;
      final msg = apiError is ApiException ? apiError.message : (e.message ?? 'Network error');
      AppLogger.e('Failed to load courses', e);
      state = state.copyWith(errorMessage: msg, isLoading: false);
    } on ApiException catch (e) {
      AppLogger.e('Failed to load courses', e);
      state = state.copyWith(errorMessage: e.message, isLoading: false);
    } catch (e) {
      AppLogger.e('Failed to load courses', e);
      state = state.copyWith(errorMessage: e.toString(), isLoading: false);
    }
  }

  /// Load course detail (with modules + quiz)
  Future<void> loadCourseDetail(String courseId) async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final repo = _ref.read(trainingRepositoryProvider);
      final course = await repo.getCourseDetail(courseId);
      state = state.copyWith(selectedCourse: course, isLoading: false);
    } on DioException catch (e) {
      final apiError = e.error;
      final msg = apiError is ApiException ? apiError.message : (e.message ?? 'Network error');
      AppLogger.e('Failed to load course detail', e);
      state = state.copyWith(errorMessage: msg, isLoading: false);
    } on ApiException catch (e) {
      AppLogger.e('Failed to load course detail', e);
      state = state.copyWith(errorMessage: e.message, isLoading: false);
    } catch (e) {
      AppLogger.e('Failed to load course detail', e);
      state = state.copyWith(errorMessage: e.toString(), isLoading: false);
    }
  }

  /// Submit quiz answers
  Future<bool> submitQuiz({
    required String courseId,
    required Map<String, String> answers,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final repo = _ref.read(trainingRepositoryProvider);
      final result = await repo.submitQuiz(
        courseId: courseId,
        answers: answers,
      );
      state = state.copyWith(
        lastQuizResult: result,
        isLoading: false,
      );
      // Reload certificates if passed
      if (result.passed) {
        await loadCertificates();
      }
      return result.passed;
    } on DioException catch (e) {
      final apiError = e.error;
      final msg = apiError is ApiException ? apiError.message : (e.message ?? 'Network error');
      AppLogger.e('Failed to submit quiz', e);
      state = state.copyWith(errorMessage: msg, isLoading: false);
      return false;
    } on ApiException catch (e) {
      AppLogger.e('Failed to submit quiz', e);
      state = state.copyWith(errorMessage: e.message, isLoading: false);
      return false;
    } catch (e) {
      AppLogger.e('Failed to submit quiz', e);
      state = state.copyWith(errorMessage: e.toString(), isLoading: false);
      return false;
    }
  }

  /// Load my certificates
  Future<void> loadCertificates() async {
    try {
      final repo = _ref.read(trainingRepositoryProvider);
      final certs = await repo.getCertificates();
      state = state.copyWith(certificates: certs);
    } on DioException catch (e) {
      AppLogger.e('Failed to load certificates', e);
    } on ApiException catch (e) {
      AppLogger.e('Failed to load certificates', e);
    } catch (e) {
      AppLogger.e('Failed to load certificates', e);
    }
  }

  void clearQuizResult() {
    state = TrainingState(
      courses: state.courses,
      selectedCourse: state.selectedCourse,
      certificates: state.certificates,
    );
  }
}

/// Training provider
final trainingProvider =
    StateNotifierProvider<TrainingNotifier, TrainingState>((ref) {
  return TrainingNotifier(ref);
});
