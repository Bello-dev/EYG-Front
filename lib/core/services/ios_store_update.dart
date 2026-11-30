import 'dart:convert';

import 'package:dio/dio.dart';

import '../models/core_models.dart';

/// Compare only public App Store releases, never Android backend releases.
Future<VersionCheckResult> checkIosStoreUpdate({
  required String appId,
  required String currentVersion,
  Dio? client,
}) async {
  if (!RegExp(r'^\d+$').hasMatch(appId)) return const VersionCheckResult();
  final ownedClient = client == null;
  final http =
      client ?? Dio(BaseOptions(connectTimeout: const Duration(seconds: 10)));
  try {
    final response = await http.get<String>(
      'https://itunes.apple.com/lookup',
      queryParameters: {'id': appId},
      options: Options(
        responseType: ResponseType.plain,
        receiveTimeout: const Duration(seconds: 10),
      ),
    );
    final data = jsonDecode(response.data ?? '{}');
    return iosUpdateFromLookup(
      data is Map<String, dynamic> ? data : const {},
      appId: appId,
      currentVersion: currentVersion,
    );
  } finally {
    if (ownedClient) http.close();
  }
}

VersionCheckResult iosUpdateFromLookup(
  Map<String, dynamic> data, {
  required String appId,
  required String currentVersion,
}) {
  final results = data['results'];
  if (results is! List || results.isEmpty || results.first is! Map) {
    return const VersionCheckResult();
  }
  final app = results.first as Map;
  final latest = app['version']?.toString() ?? '';
  if (app['trackId']?.toString() != appId ||
      app['bundleId'] != 'org.educateyounggirls.omundu' ||
      !_newer(latest, currentVersion)) {
    return const VersionCheckResult();
  }
  return VersionCheckResult(
    updateAvailable: true,
    latestVersion: latest,
    downloadUrl: 'https://apps.apple.com/app/id$appId',
  );
}

bool _newer(String latest, String installed) {
  if (!RegExp(r'^\d+(\.\d+)*$').hasMatch(latest) ||
      !RegExp(r'^\d+(\.\d+)*$').hasMatch(installed)) {
    return false;
  }
  final a = latest.split('.').map(int.parse).toList();
  final b = installed.split('.').map(int.parse).toList();
  for (var i = 0; i < a.length || i < b.length; i++) {
    final difference = (i < a.length ? a[i] : 0) - (i < b.length ? b[i] : 0);
    if (difference != 0) return difference > 0;
  }
  return false;
}
