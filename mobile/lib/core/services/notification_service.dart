import 'dart:convert';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:get/get.dart';

import '../routes/app_routes.dart';
import '../../features/chat/presentation/controllers/chat_controller.dart';

class NotificationService extends GetxService {
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  /// FCM token — read this to register with the backend
  final RxString fcmToken = ''.obs;

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'chat_messages',
    'Chat Messages',
    description: 'Notifications for incoming chat messages',
    importance: Importance.max,
    playSound: true,
    enableVibration: true,
  );

  // ─── Public init (called from main.dart) ──────────────────────────────────
  Future<NotificationService> init() async {
    await _requestPermission();
    await _setupLocalNotifications();
    await _setupAndroidChannel();
    await _getToken();
    _listenTokenRefresh();
    _handleForegroundMessages();
    _handleNotificationTaps();
    return this;
  }

  // ─── Permission ───────────────────────────────────────────────────────────
  Future<void> _requestPermission() async {
    final settings = await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    debugPrint('[FCM] Permission: ${settings.authorizationStatus}');
  }

  // ─── Local notifications ──────────────────────────────────────────────────
  Future<void> _setupLocalNotifications() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _localNotifications.initialize(
      const InitializationSettings(android: android, iOS: ios),
      onDidReceiveNotificationResponse: _onLocalNotificationTap,
    );
  }

  Future<void> _setupAndroidChannel() async {
    await _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_channel);
  }

  // ─── Token ────────────────────────────────────────────────────────────────
  Future<void> _getToken() async {
    final token = await _fcm.getToken();
    if (token != null) {
      fcmToken.value = token;
      debugPrint('[FCM] Token: $token');
    }
  }

  void _listenTokenRefresh() {
    _fcm.onTokenRefresh.listen((token) {
      fcmToken.value = token;
      debugPrint('[FCM] Token refreshed: $token');
      // Re-register the new token with the backend (best-effort)
      _reRegisterToken(token);
    });
  }

  void _reRegisterToken(String token) {
    try {
      // Lazy import to avoid circular dep — AuthRepository is registered by DI
      final repo = Get.find<dynamic>(tag: 'authRepo');
      // ignore: avoid_dynamic_calls
      repo
          .registerFcmToken(fcmToken: token, platform: _platformString())
          .catchError((_) {});
    } catch (_) {}
  }

  String _platformString() {
    // flutter/foundation import is already in scope for debugPrint
    try {
      // We check the runtime platform string without importing dart:io directly
      return const bool.fromEnvironment('dart.library.io') ? 'android' : 'web';
    } catch (_) {
      return 'android';
    }
  }

  // ─── Foreground messages ──────────────────────────────────────────────────
  void _handleForegroundMessages() {
    FirebaseMessaging.onMessage.listen((message) {
      debugPrint(
        '[FCM] Foreground: ${message.messageId}',
      ); // Suppress notification if the user is currently viewing this chat.
      final chatId = message.data['chatId'] as String?;
      if (chatId != null) {
        try {
          final currentChatId = Get.find<ChatController>().currentChatId;
          if (currentChatId == chatId) return; // user is already in this chat
        } catch (_) {}
      }
      _showLocalNotification(message);
    });
  }

  // ─── Notification taps ────────────────────────────────────────────────────
  void _handleNotificationTaps() {
    // Terminated state
    _fcm.getInitialMessage().then((message) {
      if (message != null) _navigateToChat(message.data);
    });

    // Background state
    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      _navigateToChat(message.data);
    });
  }

  void _onLocalNotificationTap(NotificationResponse response) {
    if (response.payload != null) {
      final data = jsonDecode(response.payload!) as Map<String, dynamic>;
      _navigateToChat(data);
    }
  }

  // ─── Deep link into chat ──────────────────────────────────────────────────
  void _navigateToChat(Map<String, dynamic> data) {
    final chatId = data['chatId'] as String?;
    final senderId = data['senderId'] as String?;
    if (chatId != null) {
      Get.toNamed(
        AppRoutes.chat,
        arguments: {'chatId': chatId, 'recipientId': senderId},
      );
    }
  }

  // ─── Show local notification while app is in foreground ──────────────────
  Future<void> _showLocalNotification(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;

    await _localNotifications.show(
      message.hashCode,
      notification.title,
      notification.body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.max,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: jsonEncode(message.data),
    );
  }
}
