import 'package:easy_localization/easy_localization.dart';

/// Validates an editor via [buildResult], shows feedback on failure, calls [onSuccess].
bool finishEditor<T>({
  required T? Function()? buildResult,
  required void Function(T result) onSuccess,
  required void Function(String message) showError,
  String? emptyMessageKey,
}) {
  if (buildResult == null) {
    showError(tr('admin.courses_editor_unavailable'));
    return false;
  }

  final result = buildResult();
  if (result == null) {
    showError(tr(emptyMessageKey ?? 'admin.courses_form_invalid'));
    return false;
  }

  onSuccess(result);
  return true;
}
