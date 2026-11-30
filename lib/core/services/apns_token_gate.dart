/// APNs registration can finish after the notification permission prompt.
Future<bool> waitForApnsToken({
  required Future<String?> Function() readToken,
  Future<void> Function(Duration)? wait,
  int attempts = 5,
}) async {
  final pause = wait ?? Future<void>.delayed;
  for (var attempt = 0; attempt < attempts; attempt++) {
    final token = await readToken();
    if (token != null && token.isNotEmpty) return true;
    if (attempt + 1 < attempts) {
      await pause(const Duration(milliseconds: 400));
    }
  }
  return false;
}
