import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'api_service.dart';
import 'notification_service.dart';

// Background message handler
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('🔔 [FCM BG] messageId=${message.messageId}  data=${message.data}');

  final data = message.data;
  if (data.isEmpty) return;

  // Re-initialise the local notifications plugin (new isolate = fresh state)
  final plugin = FlutterLocalNotificationsPlugin();
  const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
  await plugin.initialize(
    const InitializationSettings(android: androidSettings),
    onDidReceiveBackgroundNotificationResponse: onNotificationActionBackground,
  );

  // Show rich notification with action buttons via the shared helper
  await NotificationService.showFcmDataNotification(
    Map<String, String>.from(data.map((k, v) => MapEntry(k, v.toString()))),
    plugin: plugin,
  );
}

class FcmService {
  FcmService._();

  static String? _currentToken;

  /// Call once after Firebase.initializeApp() and after the user is logged in.
  static Future<void> initAndRegister(String uid) async {
    debugPrint('🔔 [FCM] initAndRegister started for uid=$uid');
    try {
      // Request local notification permissions (Android 13+)
      // This is often required in addition to the Firebase permission request.
      await NotificationService().requestPermission();

      final messaging = FirebaseMessaging.instance;

      // Request Firebase Messaging Permission
      final settings = await messaging.requestPermission(
        alert:       true,
        badge:       true,
        sound:       true,
        provisional: false,
      );
      debugPrint('🔔 [FCM] permission status: ${settings.authorizationStatus}');
      
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        debugPrint('⚠️ [FCM] WARNING: Notification permissions are DENIED.');
        debugPrint('   User must manually enable notifications in App Info > Notifications');
      }

      // 3. Initialise Foreground Listener
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        debugPrint('🔔 [FCM FG] Message received! data: ${message.data}');
        final data = message.data;
        if (data.isNotEmpty) {
          NotificationService.showFcmDataNotification(
            Map<String, String>.from(data.map((k, v) => MapEntry(k, v.toString()))),
          );
        }
      });

      // 4. Get / Register Token
      final token = await messaging.getToken();
      if (token == null) {
        debugPrint('🔔 [FCM] ❌ Failed to get FCM token');
        return;
      }
      _currentToken = token;
      debugPrint('🔔 [FCM] token acquired: ${token.substring(0, 15)}...');

      await ApiConfig.registerFcmToken(uid, token);

      // 5. Token Refresh Listener
      messaging.onTokenRefresh.listen((newToken) async {
        debugPrint('🔔 [FCM] token refreshed');
        _currentToken = newToken;
        await ApiConfig.registerFcmToken(uid, newToken);
      });
      
      debugPrint('🔔 [FCM] initAndRegister completed ✅');
    } catch (e) {
      debugPrint('🔴 [FCM] initAndRegister error: $e');
    }
  }

  static String? get currentToken => _currentToken;
}
