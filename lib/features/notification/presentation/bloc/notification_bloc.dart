import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vagabond/features/notification/domain/entities/notification.dart';
import 'package:vagabond/features/notification/domain/repositories/notification_repository.dart';
import 'package:vagabond/features/notification/presentation/bloc/notification_event.dart';
import 'package:vagabond/features/notification/presentation/bloc/notification_state.dart';

class NotificationBloc extends Bloc<NotificationEvent, NotificationState> {
  final NotificationRepository notificationRepository;
  final Set<String> _acknowledgedNotificationIds = <String>{};
  bool _hasVisitedNotifications = false;
  bool _isOnNotificationScreen = false;
  bool _acknowledgeNextFetch = false;

  NotificationBloc({required this.notificationRepository}) : super(const NotificationInitial()) {
    on<GetNotificationsRequested>(_onGetNotificationsRequested);
    on<MarkNotificationAsReadRequested>(_onMarkNotificationAsReadRequested);
    on<MarkAllNotificationsAsReadRequested>(_onMarkAllNotificationsAsReadRequested);
    on<DeleteNotificationRequested>(_onDeleteNotificationRequested);
    on<NotificationScreenOpened>(_onNotificationScreenOpened);
    on<NotificationScreenClosed>(_onNotificationScreenClosed);
    on<NotificationReceived>(_onNotificationReceived);
  }

  int _computeBellUnreadCount(List<NotificationEntity> notifications, int serverUnreadCount) {
    if (_isOnNotificationScreen || _acknowledgeNextFetch) {
      return 0;
    }
    if (!_hasVisitedNotifications) {
      return serverUnreadCount;
    }
    return notifications.where((n) => !n.isRead && !_acknowledgedNotificationIds.contains(n.id)).length;
  }

  Future<void> _onGetNotificationsRequested(GetNotificationsRequested event, Emitter<NotificationState> emit) async {
    final currentState = state;
    if (event.page == 1) {
      emit(const NotificationLoadInProgress());
    }

    try {
      final response = await notificationRepository.getNotifications(page: event.page, limit: event.limit);

      if (event.page == 1) {
        if (_isOnNotificationScreen || _acknowledgeNextFetch) {
          _acknowledgedNotificationIds.addAll(response.notifications.map((n) => n.id));
          _acknowledgeNextFetch = false;
        }
        final bellUnreadCount = _computeBellUnreadCount(response.notifications, response.unreadCount);
        emit(
          NotificationLoadSuccess(
            notifications: response.notifications,
            unreadCount: response.unreadCount,
            bellUnreadCount: bellUnreadCount,
            currentPage: response.currentPage,
            totalPages: response.totalPages,
            hasReachedMax: response.currentPage >= response.totalPages,
          ),
        );
      } else {
        if (currentState is NotificationLoadSuccess) {
          final mergedNotifications = [...currentState.notifications, ...response.notifications];
          if (_isOnNotificationScreen) {
            _acknowledgedNotificationIds.addAll(response.notifications.map((n) => n.id));
          }
          final bellUnreadCount = _computeBellUnreadCount(mergedNotifications, response.unreadCount);
          emit(
            NotificationLoadSuccess(
              notifications: mergedNotifications,
              unreadCount: response.unreadCount, // Use the latest unreadCount from server
              bellUnreadCount: bellUnreadCount,
              currentPage: response.currentPage,
              totalPages: response.totalPages,
              hasReachedMax: response.currentPage >= response.totalPages,
            ),
          );
        }
      }
    } catch (e) {
      emit(NotificationLoadFailure(error: e.toString().replaceAll('Exception: ', '')));
    }
  }

  Future<void> _onMarkNotificationAsReadRequested(
    MarkNotificationAsReadRequested event,
    Emitter<NotificationState> emit,
  ) async {
    final currentState = state;
    if (currentState is NotificationLoadSuccess) {
      // Optimistic update
      final updatedNotifications = currentState.notifications.map((n) {
        if (n.id == event.id) {
          return n.copyWith(isRead: true);
        }
        return n;
      }).toList();

      final wasUnread = currentState.notifications.any((n) => n.id == event.id && !n.isRead);
      final updatedUnreadCount = wasUnread
          ? (currentState.unreadCount - 1).clamp(0, double.infinity).toInt()
          : currentState.unreadCount;
      final updatedBellCount = _computeBellUnreadCount(updatedNotifications, updatedUnreadCount);

      emit(
        currentState.copyWith(
          notifications: updatedNotifications,
          unreadCount: updatedUnreadCount,
          bellUnreadCount: updatedBellCount,
        ),
      );

      try {
        await notificationRepository.markAsRead(id: event.id);
      } catch (e) {
        // Rollback on failure if needed, but usually we can just ignore or reload
      }
    }
  }

  Future<void> _onMarkAllNotificationsAsReadRequested(
    MarkAllNotificationsAsReadRequested event,
    Emitter<NotificationState> emit,
  ) async {
    final currentState = state;
    if (currentState is NotificationLoadSuccess) {
      // Optimistic update
      final updatedNotifications = currentState.notifications.map((n) {
        return n.copyWith(isRead: true);
      }).toList();

      emit(currentState.copyWith(notifications: updatedNotifications, unreadCount: 0, bellUnreadCount: 0));

      try {
        await notificationRepository.markAllAsRead();
      } catch (e) {
        // Rollback on failure if needed
      }
    }
  }

  Future<void> _onDeleteNotificationRequested(
    DeleteNotificationRequested event,
    Emitter<NotificationState> emit,
  ) async {
    final currentState = state;
    if (currentState is NotificationLoadSuccess) {
      final target = currentState.notifications.firstWhere((n) => n.id == event.id);
      final updatedNotifications = currentState.notifications.where((n) => n.id != event.id).toList();
      final updatedUnreadCount = !target.isRead
          ? (currentState.unreadCount - 1).clamp(0, double.infinity).toInt()
          : currentState.unreadCount;
      final updatedBellCount = _computeBellUnreadCount(updatedNotifications, updatedUnreadCount);

      emit(
        currentState.copyWith(
          notifications: updatedNotifications,
          unreadCount: updatedUnreadCount,
          bellUnreadCount: updatedBellCount,
        ),
      );

      try {
        await notificationRepository.deleteNotification(id: event.id);
      } catch (e) {
        // Rollback on failure if needed
      }
    }
  }

  void _onNotificationScreenOpened(NotificationScreenOpened event, Emitter<NotificationState> emit) {
    _hasVisitedNotifications = true;
    _isOnNotificationScreen = true;
    _acknowledgeNextFetch = true;

    final currentState = state;
    if (currentState is NotificationLoadSuccess) {
      _acknowledgedNotificationIds.addAll(currentState.notifications.map((n) => n.id));
      if (currentState.bellUnreadCount != 0) {
        emit(currentState.copyWith(bellUnreadCount: 0));
      }
    }
  }

  void _onNotificationScreenClosed(NotificationScreenClosed event, Emitter<NotificationState> emit) {
    _isOnNotificationScreen = false;
  }

  void _onNotificationReceived(NotificationReceived event, Emitter<NotificationState> emit) {
    final incoming = event.notification;
    if (_isOnNotificationScreen) {
      _acknowledgedNotificationIds.add(incoming.id);
    }

    final currentState = state;
    if (currentState is NotificationLoadSuccess) {
      final alreadyExists = currentState.notifications.any((n) => n.id == incoming.id);
      if (alreadyExists) return;

      final updatedList = [incoming, ...currentState.notifications];
      final updatedUnread = currentState.unreadCount + (incoming.isRead ? 0 : 1);
      final updatedBell = _computeBellUnreadCount(updatedList, updatedUnread);

      emit(
        currentState.copyWith(
          notifications: updatedList,
          unreadCount: updatedUnread,
          bellUnreadCount: updatedBell,
        ),
      );
    } else {
      final unread = incoming.isRead ? 0 : 1;
      emit(
        NotificationLoadSuccess(
          notifications: [incoming],
          unreadCount: unread,
          bellUnreadCount: _isOnNotificationScreen ? 0 : unread,
          currentPage: 1,
          totalPages: 1,
          hasReachedMax: true,
        ),
      );
    }
  }
}

// Add copyWith to NotificationEntity for easy updates
extension NotificationEntityExtension on NotificationEntity {
  NotificationEntity copyWith({
    String? id,
    String? recipient,
    dynamic sender,
    String? type,
    dynamic post,
    String? message,
    bool? isRead,
    DateTime? createdAt,
  }) {
    return NotificationEntity(
      id: id ?? this.id,
      recipient: recipient ?? this.recipient,
      sender: sender ?? this.sender,
      type: type ?? this.type,
      post: post ?? this.post,
      message: message ?? this.message,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
