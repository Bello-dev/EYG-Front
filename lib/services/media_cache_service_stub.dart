import '../features/trainning/model/training_models.dart';

class MediaCacheService {
  MediaCacheService({required Object? database}) {
    database.hashCode;
  }

  Future<String> getOrDownloadModuleAsset({
    required String courseId,
    required ModuleModel module,
    required String remoteUrl,
  }) async => remoteUrl;

  Future<String?> getCachedModuleAssetPath(ModuleModel module) async => null;

  Future<String> getOrDownloadNetworkAsset({
    required String cacheKey,
    required String remoteUrl,
    String contentType = 'ASSET',
    String? mimeType,
  }) async => remoteUrl;

  Future<String?> getCachedNetworkAssetPath({
    required String cacheKey,
    String? remoteUrl,
  }) async => null;
}
