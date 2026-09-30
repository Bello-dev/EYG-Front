class MediaCacheService {
  MediaCacheService({required Object? database}) {
    database.hashCode;
  }

  Future<String> getOrDownloadModuleAsset({
    required String courseId,
    required Object module,
    required String remoteUrl,
    void Function(double progress)? onProgress,
  }) async => remoteUrl;

  Future<String?> getCachedModuleAssetPath(Object module) async => null;

  Future<void> syncCoursePdfModules(Object course) async {}

  Future<String> getOrDownloadNetworkAsset({
    required String cacheKey,
    required String remoteUrl,
    String contentType = 'ASSET',
    String? mimeType,
    void Function(double progress)? onProgress,
  }) async => remoteUrl;

  Future<String?> getCachedNetworkAssetPath({
    required String cacheKey,
    String? remoteUrl,
  }) async => null;

  Future<void> clearAllCachedMedia() async {}
}
