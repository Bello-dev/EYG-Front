import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/admin_pin_pad.dart';
import '../../../core/auth/admin_pin_service.dart';
import '../../../core/theme/app_colors.dart';
import '../model/admin_models.dart';
import '../provider/admin_provider.dart';
import 'admin_module_upload_utils.dart';
import 'models/admin_form_results.dart';
import 'models/admin_module_save_progress.dart';

class AdminCourseActions {
  AdminCourseActions(this.ref);

  final Ref ref;

  Future<void> refreshCourse(String courseId) async {
    ref
      ..invalidate(adminCourseDetailProvider(courseId))
      ..invalidate(adminCoursesProvider((search: '', status: null)));
    await ref.read(adminCourseDetailProvider(courseId).future);
  }

  Future<AdminCourseModel?> saveCourse({
    required AdminCourseModel? existing,
    required CourseFormResult result,
    required void Function(bool saving) onSavingChanged,
    required void Function(String message, Color color) showSnack,
  }) async {
    AdminCourseModel? saved;
    await _run(
      onSavingChanged: onSavingChanged,
      showSnack: showSnack,
      action: () async {
        final repository = ref.read(adminRepositoryProvider);
        if (existing == null) {
          saved = await repository.createAdminCourse(
            title: result.title,
            description: result.description,
            minGlobalProgress: result.minGlobalProgress,
            minPassScore: result.minPassScore,
            rewardGerms: result.rewardGerms,
            isCertificationCourse: result.isCertificationCourse,
            requiredForMentorCertification:
                result.requiredForMentorCertification,
          );
        } else {
          saved = await repository.updateAdminCourse(
            existing.id,
            title: result.title,
            description: result.description,
            minGlobalProgress: result.minGlobalProgress,
            minPassScore: result.minPassScore,
            rewardGerms: result.rewardGerms,
            isCertificationCourse: result.isCertificationCourse,
            requiredForMentorCertification:
                result.requiredForMentorCertification,
          );
          await refreshCourse(existing.id);
        }
      },
      successMessage: existing == null
          ? tr('admin.courses_course_created')
          : tr('admin.courses_course_saved'),
    );
    return saved;
  }

  Future<void> saveSection({
    required AdminCourseModel course,
    required AdminSectionModel? section,
    required SectionFormResult result,
    required int orderIndex,
    required void Function(bool saving) onSavingChanged,
    required void Function(String message, Color color) showSnack,
  }) async {
    await _run(
      onSavingChanged: onSavingChanged,
      showSnack: showSnack,
      action: () async {
        final repository = ref.read(adminRepositoryProvider);
        if (section == null) {
          await repository.createAdminSection(
            courseId: course.id,
            title: result.title,
            description: result.description,
            orderIndex: orderIndex,
          );
        } else {
          await repository.updateAdminSection(
            courseId: course.id,
            sectionId: section.id,
            title: result.title,
            description: result.description,
            orderIndex: section.orderIndex,
          );
        }
        await refreshCourse(course.id);
      },
      successMessage: section == null
          ? tr('admin.courses_section_created')
          : tr('admin.courses_section_saved'),
    );
  }

  Future<void> deleteSection({
    required AdminCourseModel course,
    required AdminSectionModel section,
    required void Function(bool saving) onSavingChanged,
    required void Function(String message, Color color) showSnack,
  }) async {
    await _run(
      onSavingChanged: onSavingChanged,
      showSnack: showSnack,
      action: () async {
        await ref
            .read(adminRepositoryProvider)
            .deleteAdminSection(courseId: course.id, sectionId: section.id);
        await refreshCourse(course.id);
      },
      successMessage: tr('admin.courses_section_deleted'),
    );
  }

  Future<bool> deleteModule({
    required AdminCourseModel course,
    required AdminSectionModel section,
    required AdminModuleModel module,
    required void Function(bool saving) onSavingChanged,
    required void Function(String message, Color color) showSnack,
  }) async => _run(
    onSavingChanged: onSavingChanged,
    showSnack: showSnack,
    action: () async {
      await ref
          .read(adminRepositoryProvider)
          .deleteAdminModule(
            courseId: course.id,
            sectionId: section.id,
            moduleId: module.id,
          );
      await refreshCourse(course.id);
    },
    successMessage: tr('admin.courses_module_deleted'),
  );

  Future<bool> saveModule({
    required AdminCourseModel course,
    required AdminSectionModel section,
    required AdminModuleModel? module,
    required ModuleFormResult result,
    required int orderIndex,
    required void Function(bool saving) onSavingChanged,
    required void Function(String message, Color color) showSnack,
    PendingModuleAsset? pendingAsset,
    void Function(AdminModuleSaveProgress? progress)? onSaveProgress,
    void Function(String moduleId)? onModuleCreated,
  }) async {
    final hasAssetUpload =
        pendingAsset != null && moduleTypeNeedsAsset(result.type);
    onSavingChanged(true);
    try {
      onSaveProgress?.call(AdminModuleSaveProgress.metadata());

      final repository = ref.read(adminRepositoryProvider);
      late final AdminModuleModel saved;
      if (module == null) {
        saved = await repository.createAdminModule(
          courseId: course.id,
          sectionId: section.id,
          title: result.title,
          type: result.type,
          textContent: result.textContent,
          orderIndex: orderIndex,
          durationMinutes: result.durationMinutes,
        );
        onModuleCreated?.call(saved.id);
      } else {
        saved = await repository.updateAdminModule(
          courseId: course.id,
          sectionId: section.id,
          moduleId: module.id,
          title: result.title,
          type: result.type,
          textContent: result.textContent,
          orderIndex: module.orderIndex,
          durationMinutes: result.durationMinutes,
        );
      }

      onSaveProgress?.call(AdminModuleSaveProgress.metadata(0.05));

      try {
        if (hasAssetUpload) {
          await repository.uploadAdminModuleAsset(
            courseId: course.id,
            moduleId: saved.id,
            filename: pendingAsset.filename,
            mimeType: pendingAsset.mimeType,
            fileSize: pendingAsset.fileSize,
            fileBytes: pendingAsset.bytes,
            waitForVideoReady: result.type == 'VIDEO_MP4',
            onSendProgress: (sent, total) {
              if (total > 0) {
                onSaveProgress?.call(
                  AdminModuleSaveProgress.upload(sent / total),
                );
              }
            },
            onFinalizing: () =>
                onSaveProgress?.call(AdminModuleSaveProgress.finalizing),
            onProcessing: (fraction) => onSaveProgress?.call(
              AdminModuleSaveProgress.processing(fraction),
            ),
          );
        }

        await refreshCourse(course.id);
      } catch (error) {
        if (module == null) {
          await refreshCourse(course.id);
        }
        rethrow;
      }

      showSnack(
        module == null
            ? tr('admin.courses_module_created')
            : tr('admin.courses_module_saved'),
        AppColors.success,
      );
      return true;
    } on DioException catch (error) {
      showSnack(_errorMessage(error), AppColors.error);
      return false;
    } catch (error) {
      final message = error.toString().trim();
      showSnack(
        message.isNotEmpty && message != 'Exception'
            ? message
            : tr('admin.courses_action_failed'),
        AppColors.error,
      );
      return false;
    } finally {
      onSavingChanged(false);
      onSaveProgress?.call(null);
    }
  }

  Future<PendingModuleAsset?> pickModuleAsset({
    required String moduleType,
    required void Function(String message, Color color) showSnack,
  }) async {
    final pickerResult = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: allowedExtensionsForModule(moduleType),
      withData: true,
      withReadStream: true,
    );
    if (pickerResult == null || pickerResult.files.isEmpty) return null;

    final file = pickerResult.files.single;
    List<int>? bytes = file.bytes;
    if (bytes == null && file.readStream != null) {
      final chunks = <int>[];
      await for (final chunk in file.readStream!) {
        chunks.addAll(chunk);
      }
      bytes = chunks;
    }
    if (bytes == null || bytes.isEmpty || file.size <= 0) {
      showSnack(tr('admin.courses_asset_pick_failed'), AppColors.error);
      return null;
    }

    return PendingModuleAsset(
      filename: file.name,
      mimeType: mimeTypeForModuleFile(moduleType, file.name),
      fileSize: file.size,
      bytes: bytes,
    );
  }

  Future<void> uploadModuleAsset({
    required AdminCourseModel course,
    required AdminModuleModel module,
    required void Function(bool saving) onSavingChanged,
    required void Function(AdminModuleSaveProgress? progress) onSaveProgress,
    required void Function(String message, Color color) showSnack,
  }) async {
    final pending = await pickModuleAsset(
      moduleType: module.type,
      showSnack: showSnack,
    );
    if (pending == null) return;

    onSavingChanged(true);
    onSaveProgress(AdminModuleSaveProgress.upload(0));
    try {
      await ref
          .read(adminRepositoryProvider)
          .uploadAdminModuleAsset(
            courseId: course.id,
            moduleId: module.id,
            filename: pending.filename,
            mimeType: pending.mimeType,
            fileSize: pending.fileSize,
            fileBytes: pending.bytes,
            waitForVideoReady: module.type == 'VIDEO_MP4',
            onSendProgress: (sent, total) {
              if (total > 0) {
                onSaveProgress(AdminModuleSaveProgress.upload(sent / total));
              }
            },
            onFinalizing: () =>
                onSaveProgress(AdminModuleSaveProgress.finalizing),
            onProcessing: (fraction) =>
                onSaveProgress(AdminModuleSaveProgress.processing(fraction)),
          );
      showSnack(tr('admin.courses_asset_uploaded'), AppColors.success);
      await refreshCourse(course.id);
    } on DioException catch (error) {
      showSnack(_errorMessage(error), AppColors.error);
    } catch (_) {
      showSnack(tr('admin.courses_asset_upload_failed'), AppColors.error);
    } finally {
      onSavingChanged(false);
      onSaveProgress(null);
    }
  }

  Future<void> deleteModuleAsset({
    required AdminCourseModel course,
    required AdminSectionModel section,
    required AdminModuleModel module,
    required void Function(bool saving) onSavingChanged,
    required void Function(String message, Color color) showSnack,
  }) async {
    await _run(
      onSavingChanged: onSavingChanged,
      showSnack: showSnack,
      action: () async {
        await ref
            .read(adminRepositoryProvider)
            .deleteAdminModuleAsset(
              courseId: course.id,
              sectionId: section.id,
              moduleId: module.id,
            );
        await refreshCourse(course.id);
      },
      successMessage: tr('admin.courses_asset_deleted'),
    );
  }

  Future<void> saveSectionQuiz({
    required AdminCourseModel course,
    required AdminSectionModel section,
    required QuizFormResult result,
    required void Function(bool saving) onSavingChanged,
    required void Function(String message, Color color) showSnack,
  }) async {
    await _run(
      onSavingChanged: onSavingChanged,
      showSnack: showSnack,
      action: () async {
        await ref
            .read(adminRepositoryProvider)
            .saveAdminSectionQuiz(
              courseId: course.id,
              sectionId: section.id,
              minPassScore: result.minPassScore,
              questions: result.questions,
            );
        await refreshCourse(course.id);
      },
      successMessage: tr('admin.courses_quiz_saved'),
    );
  }

  Future<void> saveFinalQuiz({
    required AdminCourseModel course,
    required QuizFormResult result,
    required void Function(bool saving) onSavingChanged,
    required void Function(String message, Color color) showSnack,
  }) async {
    await _run(
      onSavingChanged: onSavingChanged,
      showSnack: showSnack,
      action: () async {
        await ref
            .read(adminRepositoryProvider)
            .saveAdminFinalQuiz(
              courseId: course.id,
              minPassScore: result.minPassScore,
              questions: result.questions,
            );
        await refreshCourse(course.id);
      },
      successMessage: tr('admin.courses_quiz_saved'),
    );
  }

  Future<void> validateCourse({
    required AdminCourseModel course,
    required void Function(bool saving) onSavingChanged,
    required void Function(String message, Color color) showSnack,
  }) async {
    onSavingChanged(true);
    try {
      final validation = await ref
          .read(adminRepositoryProvider)
          .validateAdminCourse(course.id);
      final message = validation.canPublish
          ? tr('admin.courses_validation_ready')
          : validation.issues.firstOrNull?.message ??
                tr('admin.courses_validation_not_ready');
      showSnack(
        message,
        validation.canPublish ? AppColors.success : AppColors.warning,
      );
      await refreshCourse(course.id);
    } on DioException catch (error) {
      showSnack(_errorMessage(error), AppColors.error);
    } catch (_) {
      showSnack(tr('admin.courses_action_failed'), AppColors.error);
    } finally {
      onSavingChanged(false);
    }
  }

  Future<void> publishCourse({
    required BuildContext context,
    required AdminCourseModel course,
    required void Function(bool saving) onSavingChanged,
    required void Function(String message, Color color) showSnack,
  }) async {
    if (!course.validation.canPublish) {
      showSnack(tr('admin.courses_publish_blocked'), AppColors.warning);
      return;
    }
    final stepUp = await ensureAdminStepUp(
      context,
      ref.read(adminPinServiceProvider),
    );
    if (stepUp == null) return;
    onSavingChanged(true);
    try {
      final validation = await ref
          .read(adminRepositoryProvider)
          .validateAdminCourse(course.id);
      if (!validation.canPublish) {
        showSnack(
          validation.issues.firstOrNull?.message ??
              tr('admin.courses_publish_blocked'),
          AppColors.warning,
        );
        await refreshCourse(course.id);
        return;
      }
      await ref
          .read(adminRepositoryProvider)
          .publishAdminCourse(course.id, stepUpToken: stepUp);
      showSnack(tr('admin.courses_course_published'), AppColors.success);
      await refreshCourse(course.id);
    } on DioException catch (error) {
      showSnack(_errorMessage(error), AppColors.error);
    } catch (_) {
      showSnack(tr('admin.courses_action_failed'), AppColors.error);
    } finally {
      onSavingChanged(false);
    }
  }

  Future<void> unpublishCourse({
    required BuildContext context,
    required AdminCourseModel course,
    required void Function(bool saving) onSavingChanged,
    required void Function(String message, Color color) showSnack,
  }) async {
    final stepUp = await ensureAdminStepUp(
      context,
      ref.read(adminPinServiceProvider),
    );
    if (stepUp == null) return;
    await _run(
      onSavingChanged: onSavingChanged,
      showSnack: showSnack,
      action: () async {
        await ref
            .read(adminRepositoryProvider)
            .unpublishAdminCourse(course.id, stepUpToken: stepUp);
        await refreshCourse(course.id);
      },
      successMessage: tr('admin.courses_course_unpublished'),
    );
  }

  Future<bool> _run({
    required Future<void> Function() action,
    required void Function(bool saving) onSavingChanged,
    required void Function(String message, Color color) showSnack,
    String? successMessage,
  }) async {
    onSavingChanged(true);
    try {
      await action();
      if (successMessage != null) {
        showSnack(successMessage, AppColors.success);
      }
      return true;
    } on DioException catch (error) {
      showSnack(_errorMessage(error), AppColors.error);
      return false;
    } catch (error) {
      final message = error.toString().trim();
      showSnack(
        message.isNotEmpty && message != 'Exception'
            ? message
            : tr('admin.courses_action_failed'),
        AppColors.error,
      );
      return false;
    } finally {
      onSavingChanged(false);
    }
  }

  String _errorMessage(DioException error) {
    final data = error.response?.data;
    if (data is Map<String, dynamic>) {
      final issues = data['issues'] as List<dynamic>?;
      if (issues != null && issues.isNotEmpty) {
        final first = issues.first;
        if (first is Map<String, dynamic>) {
          return first['message']?.toString() ??
              tr('admin.courses_action_failed');
        }
      }
      final detail = data['detail']?.toString();
      if (detail != null && detail.isNotEmpty) return detail;
    } else if (data is String && data.trim().isNotEmpty) {
      return data.trim();
    }
    final message = error.message?.trim();
    if (message != null && message.isNotEmpty) {
      return message;
    }
    return tr('admin.courses_action_failed');
  }
}

final adminCourseActionsProvider = Provider<AdminCourseActions>(
  AdminCourseActions.new,
);
