import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/database/app_database.dart';
import '../features/trainning/model/training_models.dart';

class MediaCacheService {
  MediaCacheService({required AppDatabase? database, Dio? dio})
    : _database = database ?? (throw ArgumentError.notNull('database')),
      _dio = dio ?? Dio();

  final AppDatabase _database;
  final Dio _dio;

  Future<String> getOrDownloadModuleAsset({
    required String courseId,
    required ModuleModel module,
    required String remoteUrl,
    void Function(double progress)? onProgress,
  }) async {
    final cached = await _database.getCachedMediaAsset(module.id);
    if (cached != null) {
      final cachedFile = File(cached.localPath);
      if (_canReuseCachedModuleAsset(cached, module) &&
          cachedFile.existsSync() &&
          cachedFile.lengthSync() > 0) {
        await _touchCachedAsset(cached, remoteUrl: remoteUrl);
        return cached.localPath;
      }
      if (cachedFile.existsSync()) {
        try {
          cachedFile.deleteSync();
        } catch (_) {
          // A failed delete is not fatal; the new opaque path will be used.
        }
      }
    }

    final cacheDir = await _mediaCacheDir();
    final token = _opaqueModuleToken(module);
    final filePath = p.join(cacheDir.path, '$token.bin');
    final file = File(filePath);
    if (!file.existsSync() || file.lengthSync() == 0) {
      await _downloadAtomically(
        remoteUrl,
        filePath,
        onProgress: onProgress,
      );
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
    if (!_canReuseCachedModuleAsset(cached, module)) return null;
    final file = File(cached.localPath);
    if (!file.existsSync() || file.lengthSync() == 0) return null;
    await _touchCachedAsset(cached);
    return cached.localPath;
  }

  Future<String> getOrDownloadNetworkAsset({
    required String cacheKey,
    required String remoteUrl,
    String contentType = 'ASSET',
    String? mimeType,
  }) async {
    final assetId = _assetCacheId(cacheKey);
    final cached = await _database.getCachedMediaAsset(assetId);
    if (cached != null) {
      final cachedFile = File(cached.localPath);
      if (cachedFile.existsSync() && cachedFile.lengthSync() > 0) {
        await _touchCachedAsset(cached, remoteUrl: remoteUrl);
        return cached.localPath;
      }
    }

    final cacheDir = await _mediaCacheDir();
    final token = _opaqueAssetToken(cacheKey, remoteUrl);
    final filePath = p.join(cacheDir.path, '$token.bin');
    final file = File(filePath);
    if (!file.existsSync() || file.lengthSync() == 0) {
      await _downloadAtomically(remoteUrl, filePath);
    }

    await _database.upsertCachedMediaAsset(
      CachedMediaAssetsCompanion.insert(
        moduleId: assetId,
        courseId: const Value(null),
        contentType: contentType,
        remoteUrl: remoteUrl,
        localPath: filePath,
        fileHash: const Value(null),
        mimeType: Value(mimeType),
        byteSize: Value(file.lengthSync()),
        status: const Value('ready'),
        cachedAt: Value(DateTime.now()),
        lastAccessedAt: Value(DateTime.now()),
      ),
    );
    return filePath;
  }

  Future<String?> getCachedNetworkAssetPath({
    required String cacheKey,
    String? remoteUrl,
  }) async {
    final cached = await _database.getCachedMediaAsset(_assetCacheId(cacheKey));
    if (cached == null) return null;
    if (remoteUrl != null && cached.remoteUrl != remoteUrl) return null;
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

  Future<void> syncCoursePdfModules(CourseModel course) async {
    for (final section in course.sections) {
      for (final module in section.modules) {
        if (module.type != 'PDF_DOC') continue;
        if (!module.isAssetReady || !module.hasFile) continue;
        final remoteUrl = module.resourceUrl?.trim();
        if (remoteUrl == null || remoteUrl.isEmpty) continue;

        try {
          await getOrDownloadModuleAsset(
            courseId: course.id,
            module: module,
            remoteUrl: remoteUrl,
          );
        } catch (_) {
          // Best-effort prefetch during course sync.
        }
      }
    }
  }

  Future<void> _downloadAtomically(
    String remoteUrl,
    String filePath, {
    void Function(double progress)? onProgress,
  }) async {
    final tempPath = '$filePath.download';
    final tempFile = File(tempPath);
    if (tempFile.existsSync()) {
      tempFile.deleteSync();
    }
    await _dio.download(
      remoteUrl,
      tempPath,
      onReceiveProgress: (received, total) {
        if (total <= 0 || onProgress == null) return;
        onProgress(received / total);
      },
    );
    if (!tempFile.existsSync() || tempFile.lengthSync() == 0) {
      throw StateError('Downloaded media file is empty.');
    }
    final targetFile = File(filePath);
    if (targetFile.existsSync()) {
      targetFile.deleteSync();
    }
    tempFile.renameSync(filePath);
  }

  String _assetCacheId(String cacheKey) => 'asset:$cacheKey';

  String _opaqueModuleToken(ModuleModel module) {
    final stableAssetId =
        module.fileHash ??
        module.externalAssetId ??
        module.contentFileUrl ??
        module.originalFilename ??
        module.type;
    final seed = '${module.id}:$stableAssetId';
    return _hashToken(seed);
  }

  bool _canReuseCachedModuleAsset(CachedMediaAsset cached, ModuleModel module) {
    if (cached.contentType != module.type) return false;
    final incomingHash = module.fileHash?.trim();
    final cachedHash = cached.fileHash?.trim();
    if (incomingHash != null && incomingHash.isNotEmpty) {
      return cachedHash == incomingHash;
    }
    return true;
  }

  Future<void> _touchCachedAsset(
    CachedMediaAsset cached, {
    String? remoteUrl,
  }) async {
    final file = File(cached.localPath);
    await _database.upsertCachedMediaAsset(
      CachedMediaAssetsCompanion.insert(
        moduleId: cached.moduleId,
        courseId: Value(cached.courseId),
        contentType: cached.contentType,
        remoteUrl: remoteUrl ?? cached.remoteUrl,
        localPath: cached.localPath,
        fileHash: Value(cached.fileHash),
        mimeType: Value(cached.mimeType),
        byteSize: Value(
          file.existsSync() ? file.lengthSync() : cached.byteSize,
        ),
        status: Value(cached.status),
        cachedAt: Value(cached.cachedAt),
        lastAccessedAt: Value(DateTime.now()),
      ),
    );
  }

  String _opaqueAssetToken(String cacheKey, String remoteUrl) =>
      _hashToken('$cacheKey:$remoteUrl');

  String _hashToken(String seed) => seed.codeUnits
      .fold<int>(0x811c9dc5, (hash, codeUnit) {
        final next = hash ^ codeUnit;
        return (next * 0x01000193) & 0x7fffffff;
      })
      .toRadixString(16)
      .padLeft(8, '0');
}
