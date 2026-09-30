import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:cryptography/cryptography.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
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
  static const _mediaKeyName = 'mentorher_media_cache_key_v1';
  static const _encryptedHeader = 'MHENC1';
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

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
        return _materializeForPlayback(cached.localPath, cached.moduleId);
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
      await _downloadAtomically(remoteUrl, filePath, onProgress: onProgress);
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
    return _materializeForPlayback(filePath, token);
  }

  Future<String?> getCachedModuleAssetPath(ModuleModel module) async {
    final cached = await _database.getCachedMediaAsset(module.id);
    if (cached == null) return null;
    if (!_canReuseCachedModuleAsset(cached, module)) return null;
    final file = File(cached.localPath);
    if (!file.existsSync() || file.lengthSync() == 0) return null;
    await _touchCachedAsset(cached);
    return _materializeForPlayback(cached.localPath, cached.moduleId);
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
        return _materializeForPlayback(cached.localPath, assetId);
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
    return _materializeForPlayback(filePath, token);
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
    return _materializeForPlayback(cached.localPath, _assetCacheId(cacheKey));
  }

  Future<void> clearAllCachedMedia() async {
    final cacheDir = await _mediaCacheDir();
    if (cacheDir.existsSync()) {
      await cacheDir.delete(recursive: true);
    }
    await _secureStorage.delete(key: _mediaKeyName);
  }

  Future<Directory> _mediaCacheDir() async {
    final documentsDir = await getApplicationDocumentsDirectory();
    final cacheDir = Directory(p.join(documentsDir.path, '.mh_secure_content'));
    if (!cacheDir.existsSync()) {
      cacheDir.createSync(recursive: true);
    }
    return cacheDir;
  }

  Future<String> _materializeForPlayback(
    String encryptedPath,
    String token,
  ) async {
    final encryptedFile = File(encryptedPath);
    final bytes = await encryptedFile
        .openRead(0, _encryptedHeader.length)
        .fold<List<int>>(<int>[], (all, chunk) => all..addAll(chunk));
    if (utf8.decode(bytes, allowMalformed: true) != _encryptedHeader) {
      await _encryptFile(encryptedFile, encryptedPath);
    }

    final cacheDir = await _mediaCacheDir();
    final runtimeDir = Directory(p.join(cacheDir.path, '.runtime'));
    if (!runtimeDir.existsSync()) runtimeDir.createSync(recursive: true);
    final runtimePath = p.join(runtimeDir.path, '$token.playback');
    final plain = await _decryptFile(File(encryptedPath));
    await File(runtimePath).writeAsBytes(plain, flush: true);
    return runtimePath;
  }

  Future<SecretKey> _mediaKey() async {
    final stored = await _secureStorage.read(key: _mediaKeyName);
    if (stored != null && stored.isNotEmpty) {
      return SecretKeyData(base64Url.decode(stored));
    }
    final bytes = List<int>.generate(32, (_) => Random.secure().nextInt(256));
    await _secureStorage.write(
      key: _mediaKeyName,
      value: base64UrlEncode(bytes),
    );
    return SecretKeyData(bytes);
  }

  Future<void> _encryptFile(File source, String targetPath) async {
    final algorithm = AesGcm.with256bits();
    final secretBox = await algorithm.encrypt(
      await source.readAsBytes(),
      secretKey: await _mediaKey(),
    );
    final payload = <int>[
      ...utf8.encode(_encryptedHeader),
      ...secretBox.nonce,
      ...secretBox.mac.bytes,
      ...secretBox.cipherText,
    ];
    final tempPath = '$targetPath.encrypting';
    await File(tempPath).writeAsBytes(payload, flush: true);
    if (source.path != tempPath && source.existsSync()) await source.delete();
    final target = File(targetPath);
    if (target.existsSync() && target.path != source.path) {
      await target.delete();
    }
    await File(tempPath).rename(targetPath);
  }

  Future<Uint8List> _decryptFile(File encryptedFile) async {
    final data = await encryptedFile.readAsBytes();
    const headerLength = _encryptedHeader.length;
    const nonceLength = 12;
    const macLength = 16;
    const nonceStart = headerLength;
    const macStart = nonceStart + nonceLength;
    const cipherStart = macStart + macLength;
    if (data.length <= cipherStart) throw StateError('Invalid cached media.');
    final box = SecretBox(
      data.sublist(cipherStart),
      nonce: data.sublist(nonceStart, macStart),
      mac: Mac(data.sublist(macStart, cipherStart)),
    );
    final plain = await AesGcm.with256bits().decrypt(
      box,
      secretKey: await _mediaKey(),
    );
    return Uint8List.fromList(plain);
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
    await _encryptFile(tempFile, filePath);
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

  String _hashToken(String seed) =>
      sha256.convert(utf8.encode(seed)).toString().substring(0, 32);
}
