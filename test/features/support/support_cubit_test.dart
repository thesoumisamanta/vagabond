import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vagabond/core/network/api_client.dart';
import 'package:vagabond/core/services/storage_service.dart';
import 'package:vagabond/features/support/data/datasources/support_remote_datasource.dart';
import 'package:vagabond/features/support/data/repositories/support_repository_impl.dart';
import 'package:vagabond/features/support/presentation/cubit/support_cubit.dart';

class _FakeStorageService extends StorageService {
  _FakeStorageService() : super(secureStorage: const FlutterSecureStorage());

  @override
  Future<String?> getAccessToken() async => 'mock-jwt';
}

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this._handler);

  final Future<ResponseBody> Function(RequestOptions options) _handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      _handler(options);

  @override
  void close({bool force = false}) {}
}

void main() {
  late Dio dio;
  late SupportRemoteDataSourceImpl remoteDataSource;
  late SupportCubit cubit;

  setUp(() {
    dio = Dio(BaseOptions(baseUrl: 'https://example.com/api/v1/'));
    final apiClient = ApiClient(dio: dio, storageService: _FakeStorageService());
    remoteDataSource = SupportRemoteDataSourceImpl(apiClient: apiClient);
    final repository = SupportRepositoryImpl(remoteDataSource: remoteDataSource);
    cubit = SupportCubit(supportRepository: repository);
  });

  tearDown(() async {
    await cubit.close();
  });

  test('loadMyTickets populates tickets from GET /support/tickets', () async {
    dio.httpClientAdapter = _StubAdapter((options) async {
      expect(options.path, 'support/tickets');
      expect(options.method, 'GET');
      return ResponseBody.fromString(
        jsonEncode({
          'success': true,
          'data': [
            {
              'ticketId': 'TIC-123',
              'name': 'Soumi Samanta',
              'email': 'samantasoumi10@gmail.com',
              'subject': 'Login help',
              'message': 'Need help accessing account',
              'priority': 'high',
              'status': 'open',
              'response': '',
              'createdAt': '2026-12-07T10:00:00Z',
            },
          ],
        }),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    });

    await cubit.loadMyTickets();

    expect(cubit.state.isLoadingTickets, isFalse);
    expect(cubit.state.ticketsError, isNull);
    expect(cubit.state.tickets.length, 1);
    expect(cubit.state.tickets.first.ticketId, 'TIC-123');
    expect(cubit.state.tickets.first.priority, 'high');
  });

  test('submitTicket posts payload and prepends new ticket', () async {
    dio.httpClientAdapter = _StubAdapter((options) async {
      expect(options.path, 'support/contact');
      expect(options.method, 'POST');
      return ResponseBody.fromString(
        jsonEncode({
          'success': true,
          'message': 'Support request submitted successfully.',
          'data': {
            'ticketId': 'TIC-999',
            'name': 'Soumi Samanta',
            'email': 'samantasoumi10@gmail.com',
            'subject': 'Bug report',
            'message': 'Something happened on feed',
            'priority': 'urgent',
            'status': 'open',
            'createdAt': '2026-12-07T11:00:00Z',
          },
        }),
        201,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    });

    await cubit.submitTicket(
      name: 'Soumi Samanta',
      email: 'samantasoumi10@gmail.com',
      subject: 'Bug report',
      message: 'Something happened on feed',
      priority: 'urgent',
    );

    expect(cubit.state.isSubmitting, isFalse);
    expect(cubit.state.submitError, isNull);
    expect(cubit.state.submitSuccessMessage, 'Support request submitted successfully.');
    expect(cubit.state.lastSubmittedTicket?.ticketId, 'TIC-999');
    expect(cubit.state.tickets.first.ticketId, 'TIC-999');
  });

  test('submitTicket surfaces clean error message on failure', () async {
    dio.httpClientAdapter = _StubAdapter((options) async {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: options,
          statusCode: 400,
          data: {'message': 'Subject must be between 3 and 200 characters'},
        ),
      );
    });

    await cubit.submitTicket(
      name: 'Soumi',
      email: 'samantasoumi10@gmail.com',
      subject: 'Hi',
      message: 'Valid message here',
    );

    expect(cubit.state.isSubmitting, isFalse);
    expect(cubit.state.submitError, 'Subject must be between 3 and 200 characters');
  });
}
