import 'dart:convert';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:vagabond/firebase_options.dart';

const String kVagabondNotificationChannelId = 'vagabond_notifications';
const String kVagabondNotificationChannelName = 'Vagabond Notifications';
const String kVagabondNotificationChannelDescription =
    'Likes, comments, follows, messages, and story notifications';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();
  static bool _channelInitialized = false;
  static String? activeChatId;

  static void Function(Map<String, dynamic> data)? _onNotificationTapCallback;
  static Future<void> Function(String token)? _onTokenRefreshCallback;
  static void Function(Map<String, dynamic> data)? _onForegroundFcmCallback;

  static final Map<String, DateTime> _recentNotificationKeys = <String, DateTime>{};

  static void setCallbacks({
    void Function(Map<String, dynamic> data)? onNotificationTap,
    Future<void> Function(String token)? onTokenRefresh,
    void Function(Map<String, dynamic> data)? onForegroundFcm,
  }) {
    _onNotificationTapCallback = onNotificationTap;
    _onTokenRefreshCallback = onTokenRefresh;
    _onForegroundFcmCallback = onForegroundFcm;
  }

  /// Returns true if this key has not been shown within [window], recording it
  /// to prevent duplicate taskbar banners between FCM and Socket listeners.
  @visibleForTesting
  static bool shouldShowDeduplicatedNotification(
    String? dedupKey, {
    Duration window = const Duration(seconds: 15),
    DateTime? now,
  }) {
    final trimmed = dedupKey?.trim() ?? '';
    if (trimmed.isEmpty) return true;

    final current = now ?? DateTime.now();
    _recentNotificationKeys.removeWhere((_, seenAt) => current.difference(seenAt) > window);

    final existing = _recentNotificationKeys[trimmed];
    if (existing != null && current.difference(existing) <= window) {
      return false;
    }

    _recentNotificationKeys[trimmed] = current;
    return true;
  }

  @visibleForTesting
  static void resetDeduplicationCache() {
    _recentNotificationKeys.clear();
  }

  static Future<void> _ensureChannelAndPlugin() async {
    if (_channelInitialized) return;

    const androidSettings = AndroidInitializationSettings('@drawable/ic_notification');
    const initializationSettings = InitializationSettings(android: androidSettings);

    await _notifications.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: _onNotificationResponse,
    );

    final androidPlugin =
        _notifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          kVagabondNotificationChannelId,
          kVagabondNotificationChannelName,
          description: kVagabondNotificationChannelDescription,
          importance: Importance.max,
          enableVibration: true,
          playSound: true,
        ),
      );
    }

    _channelInitialized = true;
  }

  static Future<void> initialize() async {
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    await _ensureChannelAndPlugin();

    final messaging = FirebaseMessaging.instance;

    await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // Android 13+ runtime permission
    await _notifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();

    try {
      final token = await messaging.getToken();
      debugPrint('FCM TOKEN: $token');
    } catch (e) {
      debugPrint('Failed to read FCM token: $e');
    }

    messaging.onTokenRefresh.listen((newToken) {
      debugPrint('FCM TOKEN REFRESHED: $newToken');
      _onTokenRefreshCallback?.call(newToken);
    });

    messaging.getInitialMessage().then((message) {
      if (message != null) {
        _handleRemoteNotificationTap(message);
      }
    });

    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      _handleRemoteNotificationTap(message);
    });

    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      final title = message.notification?.title ?? (message.data['title']?.toString() ?? 'Vagabond');
      final body = message.notification?.body ?? (message.data['body']?.toString() ?? '');
      final data = Map<String, dynamic>.from(message.data);

      _onForegroundFcmCallback?.call(data);

      if (_shouldSuppressForegroundBanner(data)) return;

      final dedupKey = data['notificationId']?.toString() ??
          data['messageId']?.toString() ??
          message.messageId ??
          '${title}_$body';
      if (!shouldShowDeduplicatedNotification(dedupKey)) return;

      showNotification(
        id: dedupKey.hashCode & 0x7fffffff,
        title: title,
        body: body,
        payloadData: data,
      );
    });
  }

  static bool _shouldSuppressForegroundBanner(Map<String, dynamic> data) {
    final type = data['type']?.toString();
    final chatId = data['chatId']?.toString();
    if (type == 'message' && chatId != null && chatId.isNotEmpty && chatId == activeChatId) {
      return true;
    }
    return false;
  }

  /// Displays a foreground taskbar notification triggered by a live Socket event
  /// if it wasn't already shown via FCM.
  static Future<void> showFromSocketEvent({
    required String dedupKey,
    required String title,
    required String body,
    Map<String, dynamic> data = const {},
  }) async {
    if (_shouldSuppressForegroundBanner(data)) return;
    if (!shouldShowDeduplicatedNotification(dedupKey)) return;

    await showNotification(
      id: dedupKey.hashCode & 0x7fffffff,
      title: title,
      body: body,
      payloadData: data,
    );
  }

  static void _handleRemoteNotificationTap(RemoteMessage message) {
    _onNotificationTapCallback?.call(Map<String, dynamic>.from(message.data));
  }

  static void _onNotificationResponse(NotificationResponse response) {
    final payloadStr = response.payload;
    if (payloadStr == null || payloadStr.isEmpty) {
      _onNotificationTapCallback?.call(const <String, dynamic>{});
      return;
    }
    try {
      final decoded = jsonDecode(payloadStr);
      if (decoded is Map<String, dynamic>) {
        _onNotificationTapCallback?.call(decoded);
        return;
      }
    } catch (_) {}
    _onNotificationTapCallback?.call(const <String, dynamic>{});
  }

  static Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    Map<String, dynamic>? payloadData,
  }) async {
    await _ensureChannelAndPlugin();

    const androidDetails = AndroidNotificationDetails(
      kVagabondNotificationChannelId,
      kVagabondNotificationChannelName,
      channelDescription: kVagabondNotificationChannelDescription,
      icon: '@drawable/ic_notification',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );

    const details = NotificationDetails(android: androidDetails);

    await _notifications.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: details,
      payload: payloadData != null ? jsonEncode(payloadData) : null,
    );
  }
}

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Notification payloads are displayed automatically by Android FCM in background/terminated.
  // Data-only messages do not auto-display, so show them locally.
  if (message.notification == null && message.data.isNotEmpty) {
    final title = message.data['title']?.toString() ?? 'Vagabond';
    final body = message.data['body']?.toString() ?? message.data['message']?.toString() ?? '';
    if (body.isNotEmpty) {
      await NotificationService.showNotification(
        id: DateTime.now().millisecondsSinceEpoch & 0x7fffffff,
        title: title,
        body: body,
        payloadData: Map<String, dynamic>.from(message.data),
      );
    }
  }
}
