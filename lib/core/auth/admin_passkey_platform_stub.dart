bool adminPasskeyPlatformIsSupported() => false;

Future<Map<String, dynamic>> adminPasskeyPlatformCreate(
  Map<String, dynamic> options,
) {
  throw UnsupportedError('Passkeys are only available on web.');
}

Future<Map<String, dynamic>> adminPasskeyPlatformGet(
  Map<String, dynamic> options,
) {
  throw UnsupportedError('Passkeys are only available on web.');
}
