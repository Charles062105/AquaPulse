import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../firebase_options.dart';
import '../utils/app_config.dart';

/// Top-level background handler for remote Firebase Cloud Messaging push messages.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } catch (e) {
    debugPrint('FCM background Firebase init error: $e');
  }
}

/// Coordinates two distinct notification channels:
/// 1. Local notifications triggered by the app when monitored RTDB conditions change.
/// 2. Remote push notifications delivered externally via Firebase Cloud Messaging (FCM).
class NotificationService {
  NotificationService({
    FlutterLocalNotificationsPlugin? localNotifications,
  }) : _localNotifications =
            localNotifications ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _localNotifications;

  StreamSubscription<RemoteMessage>? _onMessageSubscription;
  StreamSubscription<RemoteMessage>? _onMessageOpenedSubscription;
  bool _initialized = false;
  int _nextLocalNotificationId = 1000;

  Future<void> initialize() async {
    if (_initialized) return;

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);

    await _localNotifications.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        debugPrint('Local notification tapped: ${response.payload}');
      },
    );

    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          AppConfig.alertChannelId,
          AppConfig.alertChannelName,
          description: AppConfig.alertChannelDescription,
          importance: Importance.high,
        ),
      );
      await androidPlugin.requestNotificationsPermission();
    }

    await _initializeFirebaseMessaging();
    _initialized = true;
  }

  /// Sets up Firebase Cloud Messaging for remote push notifications sent by an external sender.
  Future<void> _initializeFirebaseMessaging() async {
    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      FirebaseMessaging.onBackgroundMessage(
        firebaseMessagingBackgroundHandler,
      );

      _onMessageSubscription?.cancel();
      _onMessageSubscription =
          FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        final title = message.notification?.title ??
            message.data['title']?.toString() ??
            'AquaPulse Alert';
        final body = message.notification?.body ??
            message.data['body']?.toString() ??
            'New tank status update received.';
        showLocalAlertNotification(
          title: title,
          body: body,
          payload: 'fcm_remote',
        );
      });

      _onMessageOpenedSubscription?.cancel();
      _onMessageOpenedSubscription =
          FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        debugPrint('Remote FCM notification opened: ${message.messageId}');
      });
    } catch (e) {
      // Do not crash if FCM token/service is temporarily unavailable offline.
      debugPrint('Firebase Messaging setup skipped or failed: $e');
    }
  }

  /// Displays a local Android notification for an in-app detected condition change
  /// or a foreground FCM push message.
  Future<void> showLocalAlertNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      AppConfig.alertChannelId,
      AppConfig.alertChannelName,
      channelDescription: AppConfig.alertChannelDescription,
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );
    const details = NotificationDetails(android: androidDetails);

    _nextLocalNotificationId = (_nextLocalNotificationId + 1) % 100000;
    await _localNotifications.show(
      id: _nextLocalNotificationId,
      title: title,
      body: body,
      notificationDetails: details,
      payload: payload,
    );
  }

  void dispose() {
    _onMessageSubscription?.cancel();
    _onMessageOpenedSubscription?.cancel();
  }
}

