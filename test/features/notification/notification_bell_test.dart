import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vagabond/features/notification/domain/entities/notification.dart';
import 'package:vagabond/features/notification/domain/repositories/notification_repository.dart';
import 'package:vagabond/features/notification/presentation/bloc/notification_bloc.dart';
import 'package:vagabond/features/notification/presentation/bloc/notification_event.dart';
import 'package:vagabond/features/notification/presentation/bloc/notification_state.dart';
import 'package:vagabond/features/notification/presentation/widgets/notification_tile.dart';

class _FakeNotificationRepository implements NotificationRepository {
  NotificationListResponse responseToReturn = const NotificationListResponse(
    notifications: [],
    currentPage: 1,
    totalPages: 1,
    unreadCount: 0,
  );

  @override
  Future<NotificationListResponse> getNotifications({int page = 1, int limit = 20}) async {
    return responseToReturn;
  }

  @override
  Future<void> markAsRead({required String id}) async {}

  @override
  Future<void> markAllAsRead() async {}

  @override
  Future<void> deleteNotification({required String id}) async {}
}

NotificationEntity _sampleNotification(String id, {bool isRead = false}) {
  return NotificationEntity(
    id: id,
    recipient: 'me',
    sender: const NotificationSender(
      id: 'u1',
      username: 'elena.roams',
      fullName: 'Elena Vance',
      profilePicture: '',
      isVerified: false,
    ),
    type: 'like',
    message: 'Elena Vance liked your post',
    isRead: isRead,
    createdAt: DateTime(2026, 12, 8, 12, 0),
  );
}

void main() {
  group('NotificationBloc bell badge visibility', () {
    late _FakeNotificationRepository repository;
    late NotificationBloc bloc;

    setUp(() {
      repository = _FakeNotificationRepository();
      bloc = NotificationBloc(notificationRepository: repository);
    });

    tearDown(() async {
      await bloc.close();
    });

    test('hides bell badge when notification screen is visited while keeping unvisited notifications unread', () async {
      repository.responseToReturn = NotificationListResponse(
        notifications: [_sampleNotification('n1'), _sampleNotification('n2')],
        currentPage: 1,
        totalPages: 1,
        unreadCount: 2,
      );

      // 1. Dashboard loads unread notifications -> bell badge shows 2
      bloc.add(const GetNotificationsRequested(page: 1));
      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<NotificationLoadSuccess>()
              .having((s) => s.unreadCount, 'unreadCount', 2)
              .having((s) => s.bellUnreadCount, 'bellUnreadCount', 2),
        ),
      );

      // 2. User opens NotificationScreen -> bellUnreadCount drops to 0, items remain unread
      bloc.add(const NotificationScreenOpened());
      bloc.add(const GetNotificationsRequested(page: 1));
      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<NotificationLoadSuccess>()
              .having((s) => s.unreadCount, 'unreadCount', 2)
              .having((s) => s.bellUnreadCount, 'bellUnreadCount', 0)
              .having((s) => s.notifications.every((n) => !n.isRead), 'all still unread', isTrue),
        ),
      );

      // 3. User taps n1 only -> n1 becomes read, n2 stays unread, bell stays 0
      bloc.add(const MarkNotificationAsReadRequested(id: 'n1'));
      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<NotificationLoadSuccess>()
              .having((s) => s.unreadCount, 'unreadCount', 1)
              .having((s) => s.bellUnreadCount, 'bellUnreadCount', 0)
              .having((s) => s.notifications[0].isRead, 'n1 read', isTrue)
              .having((s) => s.notifications[1].isRead, 'n2 unread', isFalse),
        ),
      );

      // 4. User returns to HomeTab; refreshing same unread n2 still keeps bell hidden
      bloc.add(const NotificationScreenClosed());
      repository.responseToReturn = NotificationListResponse(
        notifications: [_sampleNotification('n1', isRead: true), _sampleNotification('n2', isRead: false)],
        currentPage: 1,
        totalPages: 1,
        unreadCount: 1,
      );
      bloc.add(const GetNotificationsRequested(page: 1));
      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<NotificationLoadSuccess>()
              .having((s) => s.unreadCount, 'unreadCount', 1)
              .having((s) => s.bellUnreadCount, 'bellUnreadCount', 0),
        ),
      );

      // 5. A brand new unread notification n3 arrives -> bell badge shows 1 new notification
      repository.responseToReturn = NotificationListResponse(
        notifications: [
          _sampleNotification('n3', isRead: false),
          _sampleNotification('n1', isRead: true),
          _sampleNotification('n2', isRead: false),
        ],
        currentPage: 1,
        totalPages: 1,
        unreadCount: 2,
      );
      bloc.add(const GetNotificationsRequested(page: 1));
      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<NotificationLoadSuccess>()
              .having((s) => s.unreadCount, 'unreadCount', 2)
              .having((s) => s.bellUnreadCount, 'bellUnreadCount', 1),
        ),
      );
    });
  });

  testWidgets('NotificationTile highlights unread notifications differently from read ones', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              NotificationTile(notification: _sampleNotification('n-unread', isRead: false), onTap: () {}),
              NotificationTile(notification: _sampleNotification('n-read', isRead: true), onTap: () {}),
            ],
          ),
        ),
      ),
    );

    final containers = tester.widgetList<Container>(find.byType(Container));
    final hasUnreadFill = containers.any(
      (c) => c.decoration is BoxDecoration && (c.decoration as BoxDecoration).color == NotificationTile.unreadBackgroundColor,
    );
    final hasReadFill = containers.any(
      (c) => c.decoration is BoxDecoration && (c.decoration as BoxDecoration).color == NotificationTile.readBackgroundColor,
    );

    expect(hasUnreadFill, isTrue);
    expect(hasReadFill, isTrue);
  });
}
