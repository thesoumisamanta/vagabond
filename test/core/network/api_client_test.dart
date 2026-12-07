import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vagabond/core/network/api_client.dart';
import 'package:vagabond/core/services/storage_service.dart';

class _FakeStorageService extends StorageService {
  _FakeStorageService() : super(secureStorage: const FlutterSecureStorage());

  @override
  Future<String?> getAccessToken() async => null;
}

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this._onFetch);

  final Future<ResponseBody> Function(RequestOptions options) _onFetch;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      _onFetch(options);

  @override
  void close({bool force = false}) {}
}
// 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

void main() {
  late Dio dio;
  late ApiClient apiClient;

  setUp(() {
    dio = Dio(BaseOptions(baseUrl: 'https://example.com/api/v1/'));
    apiClient = ApiClient(dio: dio, storageService: _FakeStorageService());
  });

  test('maps connectionTimeout to a user-friendly message instead of raw Dio text', () async {
    dio.httpClientAdapter = _StubAdapter((options) async {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionTimeout,
        message: 'The request connection took longer than 0:00:15.000000 and it was aborted.',
      );
    });

    await expectLater(
      apiClient.post('auth/register'),
      throwsA(
        isA<Exception>().having(
          (e) => e.toString(),
          'message',
          'Exception: Connection timed out. Please check your internet connection and try again.',
        ),
      ),
    );
  });

  test('maps receiveTimeout to a user-friendly message', () async {
    dio.httpClientAdapter = _StubAdapter((options) async {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.receiveTimeout,
        message: 'Raw receive timeout',
      );
    });

    await expectLater(
      apiClient.get('posts'),
      throwsA(
        isA<Exception>().having(
          (e) => e.toString(),
          'message',
          'Exception: The server is taking too long to respond. Please try again.',
        ),
      ),
    );
  });

  test('maps connectionError to a user-friendly message', () async {
    dio.httpClientAdapter = _StubAdapter((options) async {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
        message: 'SocketException: Failed host lookup',
      );
    });

    await expectLater(
      apiClient.get('posts'),
      throwsA(
        isA<Exception>().having(
          (e) => e.toString(),
          'message',
          'Exception: Unable to connect to the server. Please check your internet connection.',
        ),
      ),
    );
  });

  test('preserves backend message when response JSON includes message', () async {
    dio.httpClientAdapter = _StubAdapter((options) async {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: options,
          statusCode: 400,
          data: {'message': 'Email already exists'},
        ),
      );
    });

    await expectLater(
      apiClient.post('auth/register'),
      throwsA(
        isA<Exception>().having(
          (e) => e.toString(),
          'message',
          'Exception: Email already exists',
        ),
      ),
    );
  });

  test('maps non-JSON 502 response to friendly server error message', () async {
    dio.httpClientAdapter = _StubAdapter((options) async {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: options,
          statusCode: 502,
          data: '<html>502 Bad Gateway</html>',
        ),
      );
    });

    await expectLater(
      apiClient.post('auth/register'),
      throwsA(
        isA<Exception>().having(
          (e) => e.toString(),
          'message',
          'Exception: Server error. Please try again later.',
        ),
      ),
    );
  });
}
