import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'api_service.dart';

// Common handler for notification actions
Future<void> _handleActionCommon(NotificationResponse response, String logTag) async {
  debugPrint('🔔 [$logTag] Handler started. actionId=${response.actionId} payload=${response.payload}');

  if (response.payload == null || response.actionId == null) {
    debugPrint('🔔 [$logTag] Missing payload or actionId. Skipping.');
    return;
  }

  try {
    final payloadStr = response.payload;
    if (payloadStr == null) {
      debugPrint('🔔 [$logTag] Error: Payload is null.');
      return;
    }

    final Map<String, dynamic> data = jsonDecode(payloadStr);
    final uid   = data['uid'] ?? data['firebase_uid']; // Fallback for various naming conventions
    final type  = data['notification_type'];
    final slot  = data['slot_label'];
    final date  = data['date'];
    final action = response.actionId;

    if (action == null) {
      debugPrint('🔔 [$logTag] Error: ActionId is null.');
      return;
    }

    if (uid == null || type == null || slot == null) {
      debugPrint('🔔 [$logTag] Incomplete data: uid=$uid, type=$type, slot=$slot. Skipping.');
      return;
    }

    debugPrint('🔔 [$logTag] Processing: uid=$uid type=$type slot=$slot action=$action');
    await HealthApiService.quickLogBackground(
      uid: uid.toString(),
      notificationType: type.toString(),
      slotLabel: slot.toString(),
      action: action,
      date: date?.toString(),
    ).timeout(const Duration(seconds: 45));
    
    debugPrint('🔔 [$logTag] Interaction logged successfully ✅');
  } catch (e) {
    debugPrint('🔔 [$logTag] Exception in handler: $e');
  }
}

@pragma('vm:entry-point')
Future<void> onNotificationActionBackground(NotificationResponse response) async {
  WidgetsFlutterBinding.ensureInitialized();
  await _handleActionCommon(response, 'NOTIF BG');
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  /// High importance channel for health reminders
  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'trivita_notifications',
    'Health Reminders',
    description: 'Notifications for sleep, hydration, and nutrition logs.',
    importance: Importance.max,
    playSound: true,
    enableVibration: true,
  );

  Future<void> init() async {
    if (_initialized) return;

    debugPrint('🔔 [NOTIF] Initializing NotificationService');

    // 1. Android settings
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    
    // 2. iOS settings
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: false, 
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    // 3. Overall settings
    const initSettings = InitializationSettings(android: androidInit, iOS: iosInit);

    // 4. Initialize plugin
    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onActionForeground,
      onDidReceiveBackgroundNotificationResponse: onNotificationActionBackground,
    );

    // 5. Create Android channel
    final androidImp = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (androidImp != null) {
      await androidImp.createNotificationChannel(_channel);
      debugPrint('🔔 [NOTIF] Android channel created');
    }

    _initialized = true;
  }

  /// Foreground action handler (app is open)
  static void _onActionForeground(NotificationResponse response) {
    debugPrint('🔔 [NOTIF FG] Callback received. actionId=${response.actionId}');
    _handleActionCommon(response, 'NOTIF FG');
  }

  /// Helper to show a notification from FCM data payload
  static Future<void> showFcmDataNotification(
    Map<String, String> data, {
    FlutterLocalNotificationsPlugin? plugin,
  }) async {
    // Use the shared instance's plugin to ensure callbacks are registered
    final p = plugin ?? NotificationService()._plugin;
    
    final type = data['notification_type'] ?? 'general';
    final title = data['title'] ?? 'Health Reminder';
    final body = data['body'] ?? 'Time for a health check!';
    final actionsStr = data['actions'] ?? 'yes,need_15_min,need_30_min';
    final actions = actionsStr.split(',');

    // Map action IDs to labels
    final labels = {
      'yes': 'Yes',
      'need_15_min': '15 min',
      'need_30_min': '30 min',
    };

    final androidActions = actions.map((a) {
      return AndroidNotificationAction(
        a,
        labels[a] ?? a,
        showsUserInterface: true, // Bring app to foreground for redirection/visual feedback
        cancelNotification: true,
      );
    }).toList();

    await p.show(
      DateTime.now().hashCode, // More unique than millisecond
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.max,
          priority: Priority.high,
          ticker: 'ticker',
          actions: androidActions,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
  payload: jsonEncode(data),
    );
  }

  /// Check if the app was launched via a notification action button.
  /// This is crucial for handling killed-app interactions.
  Future<void> handleAppLaunchDetails() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details != null && details.didNotificationLaunchApp && details.notificationResponse != null) {
      debugPrint('🔔 [NOTIF] App launched via notification action: ${details.notificationResponse!.actionId}');
      await _handleActionCommon(details.notificationResponse!, 'NOTIF LAUNCH');
    }
  }

  Future<void> requestPermission() async {
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      await android.requestNotificationsPermission();
    }
  }
}
