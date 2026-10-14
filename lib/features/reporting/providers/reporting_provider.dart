import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/service_locator.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/network/api_exceptions.dart';
import '../model/report_model.dart';

/// Reporting state
class ReportingState {
  const ReportingState({
    this.isLoading = false,
    this.errorMessage,
    this.myReports = const [],
    this.pendingRisks = const [],
  });
  final bool isLoading;
  final String? errorMessage;
  final List<ReportModel> myReports;
  final List<RiskFlagModel> pendingRisks;

  ReportingState copyWith({
    bool? isLoading,
    String? errorMessage,
    List<ReportModel>? myReports,
    List<RiskFlagModel>? pendingRisks,
  }) => ReportingState(
    isLoading: isLoading ?? this.isLoading,
    errorMessage: errorMessage,
    myReports: myReports ?? this.myReports,
    pendingRisks: pendingRisks ?? this.pendingRisks,
  );
}

/// Reporting Notifier
class ReportingNotifier extends StateNotifier<ReportingState> {
  ReportingNotifier(this._ref) : super(const ReportingState());
  final Ref _ref;

  /// Load my reports
  Future<void> loadMyReports() async {
    state = state.copyWith(isLoading: true);

    try {
      final repo = _ref.read(reportRepositoryProvider);
      final result = await repo.getMyReports();
      state = state.copyWith(myReports: result.items, isLoading: false);
    } on DioException catch (e) {
      final apiError = e.error;
      final msg = apiError is ApiException
          ? apiError.message
          : (e.message ?? tr('common.network_error'));
      AppLogger.e('Failed to load reports', e);
      state = state.copyWith(errorMessage: msg, isLoading: false);
    } on ApiException catch (e) {
      AppLogger.e('Failed to load reports', e);
      state = state.copyWith(errorMessage: e.message, isLoading: false);
    } catch (e) {
      AppLogger.e('Failed to load reports', e);
      state = state.copyWith(errorMessage: e.toString(), isLoading: false);
    }
  }

  /// Submit a mentoring session report using backend session payload.
  Future<bool> submitSessionReport({
    required DateTime weekStartDate,
    required List<ReportSessionInputModel> sessions,
    String? notes,
    String? sessionType,
    int? durationMinutes,
    double? gpsLat,
    double? gpsLong,
    List<String> proofKeys = const [],
  }) async {
    state = state.copyWith(isLoading: true);

    try {
      final repo = _ref.read(reportRepositoryProvider);
      await repo.submitSessionReport(
        weekStartDate: weekStartDate,
        sessions: sessions,
        notes: notes,
        sessionType: sessionType,
        durationMinutes: durationMinutes,
        gpsLat: gpsLat,
        gpsLong: gpsLong,
        proofKeys: proofKeys,
      );
      await loadMyReports();
      state = state.copyWith(isLoading: false);
      return true;
    } on DioException catch (e) {
      final apiError = e.error;
      String msg;
      if (apiError is ApiException) {
        if (apiError.statusCode == 403) {
          msg = tr('reporting.certification_required');
        } else {
          msg = apiError.message;
        }
      } else {
        msg = e.message ?? tr('common.network_error');
      }
      AppLogger.e('Failed to submit session report', e);
      state = state.copyWith(errorMessage: msg, isLoading: false);
      return false;
    } on ApiException catch (e) {
      final msg = e.statusCode == 403
          ? tr('reporting.certification_required')
          : e.message;
      AppLogger.e('Failed to submit session report', e);
      state = state.copyWith(errorMessage: msg, isLoading: false);
      return false;
    } catch (e) {
      AppLogger.e('Failed to submit session report', e);
      state = state.copyWith(errorMessage: e.toString(), isLoading: false);
      return false;
    }
  }

  /// Submit proxy session report on behalf of a mentor (SECTOR_CHIEF+).
  Future<bool> submitProxySessionReport({
    required String authorMentorId,
    required DateTime weekStartDate,
    required List<ReportSessionInputModel> sessions,
    String? notes,
    List<String> proofKeys = const [],
  }) async {
    state = state.copyWith(isLoading: true);

    try {
      final repo = _ref.read(reportRepositoryProvider);
      await repo.submitProxyReport(
        authorMentorId: authorMentorId,
        weekStartDate: weekStartDate,
        sessions: sessions,
        notes: notes,
        proofKeys: proofKeys,
      );
      state = state.copyWith(isLoading: false);
      return true;
    } on DioException catch (e) {
      final apiError = e.error;
      final msg = apiError is ApiException
          ? apiError.message
          : (e.message ?? tr('common.network_error'));
      AppLogger.e('Failed to submit proxy report', e);
      state = state.copyWith(errorMessage: msg, isLoading: false);
      return false;
    } on ApiException catch (e) {
      AppLogger.e('Failed to submit proxy report', e);
      state = state.copyWith(errorMessage: e.message, isLoading: false);
      return false;
    } catch (e) {
      AppLogger.e('Failed to submit proxy report', e);
      state = state.copyWith(errorMessage: e.toString(), isLoading: false);
      return false;
    }
  }

  /// Load pending risk flags (SECTOR_CHIEF+)
  Future<void> loadPendingRisks() async {
    try {
      final repo = _ref.read(reportRepositoryProvider);
      final result = await repo.getPendingRisks();
      state = state.copyWith(pendingRisks: result.items);
    } on DioException catch (e) {
      AppLogger.e('Failed to load risks', e);
    } on ApiException catch (e) {
      AppLogger.e('Failed to load risks', e);
    } catch (e) {
      AppLogger.e('Failed to load risks', e);
    }
  }

  /// Resolve a risk flag
  Future<bool> resolveRisk({
    required String riskId,
    required String resolutionNote,
  }) async {
    state = state.copyWith(isLoading: true);

    try {
      final repo = _ref.read(reportRepositoryProvider);
      await repo.resolveRisk(riskId: riskId, resolutionNote: resolutionNote);
      await loadPendingRisks();
      state = state.copyWith(isLoading: false);
      return true;
    } on DioException catch (e) {
      final apiError = e.error;
      final msg = apiError is ApiException
          ? apiError.message
          : (e.message ?? tr('common.network_error'));
      AppLogger.e('Failed to resolve risk', e);
      state = state.copyWith(errorMessage: msg, isLoading: false);
      return false;
    } on ApiException catch (e) {
      AppLogger.e('Failed to resolve risk', e);
      state = state.copyWith(errorMessage: e.message, isLoading: false);
      return false;
    } catch (e) {
      AppLogger.e('Failed to resolve risk', e);
      state = state.copyWith(errorMessage: e.toString(), isLoading: false);
      return false;
    }
  }
}

/// Reporting provider
final reportingProvider =
    StateNotifierProvider<ReportingNotifier, ReportingState>(
      ReportingNotifier.new,
    );
