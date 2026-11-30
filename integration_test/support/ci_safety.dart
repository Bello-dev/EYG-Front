/// Never start the CI application with its default production endpoint.
bool isSafeIosSmokeEnvironment({
  required bool isIos,
  required bool enabled,
  required String flavor,
  required String apiBaseUrl,
}) {
  final uri = Uri.tryParse(apiBaseUrl);
  return isIos &&
      enabled &&
      flavor == 'dev' &&
      uri?.scheme == 'http' &&
      uri?.host == '127.0.0.1' &&
      uri?.port == 9 &&
      uri?.path == '/api';
}
