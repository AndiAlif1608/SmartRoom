import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

class MessagingService {
  MessagingService({FirebaseMessaging? messaging})
      : _messaging = messaging ?? FirebaseMessaging.instance;

  final FirebaseMessaging _messaging;
  String? lastToken;

  Future<void> initialize() => init();

  Future<void> init({
    void Function(RemoteMessage message)? onForegroundMessage,
    void Function(RemoteMessage message)? onNotificationOpened,
  }) async {
    try {
      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      debugPrint('FCM permission status: ${settings.authorizationStatus}');

      final token = await _messaging.getToken();
      lastToken = token;
      debugPrint('FCM Token: $token');

      _messaging.onTokenRefresh.listen((newToken) {
        lastToken = newToken;
        debugPrint('FCM Token refreshed: $newToken');
      });

      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        debugPrint(
          'FCM foreground: ${message.notification?.title ?? ''} | '
          '${message.notification?.body ?? ''} | data=${message.data}',
        );
        onForegroundMessage?.call(message);
      });

      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        debugPrint('FCM opened from background: ${message.messageId}');
        onNotificationOpened?.call(message);
      });

      final initialMessage = await _messaging.getInitialMessage();
      if (initialMessage != null) {
        debugPrint('FCM opened from terminated: ${initialMessage.messageId}');
        onNotificationOpened?.call(initialMessage);
      }
    } catch (e) {
      debugPrint('MessagingService init skipped: $e');
    }
  }
}
