import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/di/service_locator.dart';
import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';
import '../core/network/api_exceptions.dart';
import '../features/offline_learners/model/offline_learner_model.dart';

class OfflineLearnersRepository {
  OfflineLearnersRepository({required ApiClient apiClient})
    : _apiClient = apiClient;

  final ApiClient _apiClient;

  Future<List<OfflineLearnerModel>> list() async {
    try {
      final response = await _apiClient.get(ApiEndpoints.offlineLearners);
      final data = response.data;
      if (data is! List) return const [];
      return data
          .whereType<Map>()
          .map(
            (e) => OfflineLearnerModel.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList();
    } on DioException catch (e) {
      throw _asApi(e);
    }
  }

  Future<OfflineLearnerModel> getDetail(String userId) async {
    try {
      final response = await _apiClient.get(
        ApiEndpoints.offlineLearnerDetail(userId),
      );
      return OfflineLearnerModel.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (e) {
      throw _asApi(e);
    }
  }

  Future<OfflineLearnerModel> create({
    required String firstName,
    required String lastName,
    required String role,
    String? courseId,
    String displayName = '',
  }) async {
    try {
      final response = await _apiClient.post(
        ApiEndpoints.offlineLearners,
        data: {
          'first_name': firstName,
          'last_name': lastName,
          'role': role,
          if (courseId != null && courseId.isNotEmpty) 'course_id': courseId,
          if (displayName.isNotEmpty) 'display_name': displayName,
        },
      );
      return OfflineLearnerModel.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (e) {
      throw _asApi(e);
    }
  }

  Future<OfflineLearnerModel> recordProgress({
    required String userId,
    required String courseId,
    required List<String> moduleIds,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiEndpoints.offlineLearnerProgress(userId),
        data: {'course_id': courseId, 'module_ids': moduleIds},
      );
      return OfflineLearnerModel.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (e) {
      throw _asApi(e);
    }
  }

  Future<OfflineLearnerModel> recordFinalExam({
    required String userId,
    required String courseId,
    required int scorePercent,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiEndpoints.offlineLearnerFinalExam(userId),
        data: {'course_id': courseId, 'score_percent': scorePercent},
      );
      return OfflineLearnerModel.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (e) {
      throw _asApi(e);
    }
  }

  ApiException _asApi(DioException e) {
    final apiError = e.error;
    if (apiError is ApiException) return apiError;
    final detail = e.response?.data;
    var message = e.message ?? 'Network error';
    if (detail is Map && detail['detail'] != null) {
      message = detail['detail'].toString();
    }
    return ApiException(message: message, statusCode: e.response?.statusCode);
  }
}

final offlineLearnersRepositoryProvider = Provider<OfflineLearnersRepository>((
  ref,
) {
  return OfflineLearnersRepository(apiClient: ref.watch(apiClientProvider));
});

final offlineLearnersProvider =
    FutureProvider.autoDispose<List<OfflineLearnerModel>>((ref) async {
      return ref.watch(offlineLearnersRepositoryProvider).list();
    });

final offlineLearnerDetailProvider = FutureProvider.autoDispose
    .family<OfflineLearnerModel, String>((ref, userId) async {
      return ref.watch(offlineLearnersRepositoryProvider).getDetail(userId);
    });
