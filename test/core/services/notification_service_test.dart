import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vagabond/core/network/api_client.dart';
import 'package:vagabond/core/services/google_sign_in_service.dart';
import 'package:vagabond/core/services/notification_service.dart';
import 'package:vagabond/core/services/storage_service.dart';
import 'package:vagabond/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:vagabond/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:vagabond/features/notification/domain/entities/notification.dart';
import 'package:vagabond/features/notification/domain/repositories/notification_repository.dart';
import 'package:vagabond/features/notification/presentation/bloc/notification_bloc.dart';
import 'package:vagabond/features/notification/presentation/bloc/notification_event.dart';
import 'package:vagabond/features/notification/presentation/bloc/notification_state.dart';

class _InMemoryStorageService extends StorageService {
  _InMemoryStorageService() : super(secureStorage: const FlutterSecureStorage());

  @override
  Future<String?> getAccessToken() async => 'jwt-token';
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

class _FakeGoogleSignInService extends GoogleSignInService {}

class _FakeNotificationRepository implements NotificationRepository {
  @override
  Future<NotificationListResponse> getNotifications({int page = 1, int limit = 20}) async =>
      const NotificationListResponse(notifications: [], currentPage: 1, totalPages: 1, unreadCount: 0);

  @override
  Future<void> markAsRead({required String id}) async {}

  @override
  Future<void> markAllAsRead() async {}

  @override
  Future<void> deleteNotification({required String id}) async {}
}

void main() {
  group('NotificationService deduplication', () {
    setUp(NotificationService.resetDeduplicationCache);

    test('deduplicates repeated notification keys within window and allows after expiry', () {
      final t0 = DateTime(2026, 12, 9, 10, 0, 0);
      expect(NotificationService.shouldShowDeduplicatedNotification('notif-1', now: t0), isTrue);
      expect(
        NotificationService.shouldShowDeduplicatedNotification('notif-1', now: t0.add(const Duration(seconds: 5))),
        isFalse,
      );
      expect(
        NotificationService.shouldShowDeduplicatedNotification('notif-2', now: t0.add(const Duration(seconds: 5))),
        isTrue,
      );
      expect(
        NotificationService.shouldShowDeduplicatedNotification('notif-1', now: t0.add(const Duration(seconds: 20))),
        isTrue,
      );
    });
  });

  group('FCM token sync & login payload', () {
    test('AuthRepositoryImpl.syncFcmToken calls PUT auth/fcm-token with provided token', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://example.com/api/v1/'));
      String? sentPath;
      String? sentMethod;
      dynamic sentData;

      dio.httpClientAdapter = _StubAdapter((options) async {
        sentPath = options.path;
        sentMethod = options.method;
        sentData = options.data;
        return ResponseBody.fromString(
          jsonEncode({'success': true, 'message': 'FCM token updated successfully', 'data': null}),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final apiClient = ApiClient(dio: dio, storageService: _InMemoryStorageService());
      final repo = AuthRepositoryImpl(
        remoteDataSource: AuthRemoteDataSourceImpl(apiClient: apiClient),
        storageService: _InMemoryStorageService(),
        googleSignInService: _FakeGoogleSignInService(),
      );

      await repo.syncFcmToken(token: 'fcm-device-token-123');

      expect(sentMethod, 'PUT');
      expect(sentPath, 'auth/fcm-token');
      expect(sentData, {'fcmToken': 'fcm-device-token-123'});
    });

    test('AuthRemoteDataSourceImpl.login includes fcmToken when supplied', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://example.com/api/v1/'));
      dynamic sentData;

      dio.httpClientAdapter = _StubAdapter((options) async {
        expect(options.path, 'auth/login');
        expect(options.method, 'POST');
        sentData = options.data;
        return ResponseBody.fromString(
          jsonEncode({
            'success': true,
            'message': 'Login successful',
            'data': {'accessToken': 'a', 'refreshToken': 'r'},
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final apiClient = ApiClient(dio: dio, storageService: _InMemoryStorageService());
      final ds = AuthRemoteDataSourceImpl(apiClient: apiClient);

      await ds.login(emailOrUsername: 'soumi', password: 'secret', fcmToken: 'fcm-login-token');
      expect(sentData, {
        'emailOrUsername': 'soumi',
        'password': 'secret',
        'fcmToken': 'fcm-login-token',
      });
    });
  });

  group('NotificationBloc live socket NotificationReceived', () {
    test('prepends live notification and increments unreadCount & bellUnreadCount', () async {
      final bloc = NotificationBloc(notificationRepository: _FakeNotificationRepository());
      addTearDown(bloc.close);

      final entity = NotificationEntity(
        id: 'n-live-1',
        recipient: 'me',
        sender: const NotificationSender(
          id: 'u2',
          username: 'elena.roams',
          fullName: 'Elena Vance',
          profilePicture: '',
          isVerified: false,
        ),
        type: 'follow',
        message: 'elena.roams started following you',
        isRead: false,
        createdAt: DateTime(2026, 12, 9, 10, 0),
      );

      bloc.add(NotificationReceived(notification: entity));

      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<NotificationLoadSuccess>()
              .having((s) => s.notifications.length, 'count', 1)
              .having((s) => s.unreadCount, 'unread', 1)
              .having((s) => s.bellUnreadCount, 'bellUnread', 1),
        ),
      );
    });
  });
}
