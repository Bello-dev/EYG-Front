import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/core/network/api_client.dart';
import 'package:mentor_her/core/network/api_endpoints.dart';
import 'package:mentor_her/repositories/notification_repository.dart';

class RecordingApiClient extends Fake implements ApiClient {
  String? lastPath;
  dynamic lastData;
  Options? lastOptions;

  @override
  Future<Response<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    lastPath = path;
    lastData = data;
    lastOptions = options;
    return Response<T>(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
    );
  }
}

void main() {
  test('registerDevice announces push protocol v2', () async {
    final apiClient = RecordingApiClient();
    final repository = NotificationRepository(apiClient: apiClient);

    await repository.registerDevice(
      token: 'device-token',
      pushProtocolVersion: 2,
    );

    expect(apiClient.lastPath, ApiEndpoints.registerDevice);
    expect(apiClient.lastData, {
      'token': 'device-token',
      'platform': 'ANDROID',
      'push_protocol_version': 2,
    });
  });

  test('unregisterDevice sends a snapshotted JWT as Bearer', () async {
    final apiClient = RecordingApiClient();
    final repository = NotificationRepository(apiClient: apiClient);

    await repository.unregisterDevice(
      token: 'device-token',
      accessToken: 'snapshotted-jwt',
    );

    expect(apiClient.lastPath, ApiEndpoints.unregisterDevice);
    expect(apiClient.lastData, {'token': 'device-token'});
    expect(
      apiClient.lastOptions?.headers?['Authorization'],
      'Bearer snapshotted-jwt',
    );
  });
}
