import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/di/current_user_provider.dart';
import '../../core/di/service_locator.dart';

/// Account-scoped snapshots; mutations still require server validation.
Future<Map<String, dynamic>> loadSupervisionSnapshot(
  WidgetRef ref,
  String path,
) async {
  final user = ref.read(currentUserProvider).valueOrNull;
  final database = ref.read(appDatabaseProvider);
  final key = 'supervision:${user?.id}:$path';
  try {
    final response = await ref.read(apiClientProvider).get<dynamic>(path);
    final data = <String, dynamic>{'payload': response.data, 'offline': false};
    if (database != null && user != null) {
      await database
          .into(database.cachedResources)
          .insertOnConflictUpdate(
            CachedResourcesCompanion.insert(
              resourceId: key,
              title: 'supervision',
              rawJson: jsonEncode(data),
              cachedAt: Value(DateTime.now()),
            ),
          );
    }
    return data;
  } on DioException catch (error) {
    if (database == null || user == null || error.response != null) rethrow;
    final cached = await (database.select(
      database.cachedResources,
    )..where((row) => row.resourceId.equals(key))).getSingleOrNull();
    if (cached == null) rethrow;
    return {
      ...Map<String, dynamic>.from(jsonDecode(cached.rawJson) as Map),
      'offline': true,
    };
  }
}
