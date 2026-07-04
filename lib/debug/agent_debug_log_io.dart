import 'dart:convert';
import 'dart:io';

const _logPath =
    '/home/bello-dev/EducateYounGirl/.cursor/debug-40a142.log';
const _sessionId = '40a142';

void writeAgentDebugLog({
  required String location,
  required String message,
  required String hypothesisId,
  Map<String, Object?> data = const {},
  String runId = 'pre-fix',
}) {
  final payload = <String, Object?>{
    'sessionId': _sessionId,
    'runId': runId,
    'hypothesisId': hypothesisId,
    'location': location,
    'message': message,
    'data': data,
    'timestamp': DateTime.now().millisecondsSinceEpoch,
  };

  // #region agent log
  try {
    File(_logPath).writeAsStringSync(
      '${jsonEncode(payload)}\n',
      mode: FileMode.append,
      flush: true,
    );
  } catch (_) {}
  // #endregion
}
