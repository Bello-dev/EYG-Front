import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/database/app_database.dart';
import '../features/trainning/model/training_models.dart';

class MediaCacheService {
  MediaCacheService({required AppDatabase database, Dio? dio})
    : _database = database,
      _dio = dio ?? Dio();

  final AppDatabase _database;
  final Dio _dio;

  Future<String> getOrDownloadModuleAsset({
    required String courseId,
    required ModuleModel module,
    required String remoteUrl,
  }) async {
    final cached = await _database.getCachedMediaAsset(module.id);
    if (cached != null &&
        cached.remoteUrl == remoteUrl &&
        cached.fileHash == module.fileHash &&
        File(cached.localPath).existsSync() &&
        File(cached.localPath).lengthSync() > 0) {
      await _database.upsertCachedMediaAsset(
        CachedMediaAssetsCompanion.insert(
          moduleId: cached.moduleId,
          courseId: Value(cached.courseId),
          contentType: cached.contentType,
          remoteUrl: cached.remoteUrl,
          localPath: cached.localPath,
          fileHash: Value(cached.fileHash),
          mimeType: Value(cached.mimeType),
          byteSize: Value(cached.byteSize),
          status: Value(cached.status),
          cachedAt: Value(cached.cachedAt),
          lastAccessedAt: Value(DateTime.now()),
        ),
      );
      return cached.localPath;
    }

    final cacheDir = await _mediaCacheDir();
    final token = _opaqueModuleToken(module);
    final filePath = p.join(cacheDir.path, '$token.bin');
    final file = File(filePath);
    if (!file.existsSync() || file.lengthSync() == 0) {
      await _dio.download(remoteUrl, filePath);
    }

    await _database.upsertCachedMediaAsset(
      CachedMediaAssetsCompanion.insert(
        moduleId: module.id,
        courseId: Value(courseId),
        contentType: module.type,
        remoteUrl: remoteUrl,
        localPath: filePath,
        fileHash: Value(module.fileHash),
        mimeType: Value(module.mimeType),
        byteSize: Value(file.lengthSync()),
        status: const Value('ready'),
        cachedAt: Value(DateTime.now()),
        lastAccessedAt: Value(DateTime.now()),
      ),
    );
    return filePath;
  }

  Future<String?> getCachedModuleAssetPath(ModuleModel module) async {
    final cached = await _database.getCachedMediaAsset(module.id);
    if (cached == null) return null;
    final file = File(cached.localPath);
    if (!file.existsSync() || file.lengthSync() == 0) return null;
    return cached.localPath;
  }

  Future<Directory> _mediaCacheDir() async {
    final documentsDir = await getApplicationDocumentsDirectory();
    final cacheDir = Directory(p.join(documentsDir.path, '.mh_secure_content'));
    if (!cacheDir.existsSync()) {
      cacheDir.createSync(recursive: true);
    }
    return cacheDir;
  }

  String _opaqueModuleToken(ModuleModel module) {
    final seed = '${module.id}:${module.fileHash ?? module.resourceUrl ?? ''}';
    return seed.codeUnits
        .fold<int>(0x811c9dc5, (hash, codeUnit) {
          final next = hash ^ codeUnit;
          return (next * 0x01000193) & 0x7fffffff;
        })
        .toRadixString(16)
        .padLeft(8, '0');
  }
}
