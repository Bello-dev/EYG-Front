class MediaCacheService {
  MediaCacheService({required Object? database}) {
    database.hashCode;
  }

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
