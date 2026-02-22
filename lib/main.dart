import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'firebase_options.dart';
import 'core/theme/app_theme.dart';
import 'core/auth_guard.dart';
import 'providers/theme_provider.dart';
import 'services/notification_service.dart';
import 'services/fcm_service.dart';
import 'services/api_service.dart';

void main() {
  runZonedGuarded(_actualMain, (error, stack) {
    debugPrint('🔴 [ZONE] Uncaught exception: $error\n$stack');
  });
}

Future<void> _actualMain() async {
  debugPrint('🟢 [BOOT] Step 1 — WidgetsFlutterBinding');
  WidgetsFlutterBinding.ensureInitialized();

  // Catch Flutter framework errors (widget build errors etc.)
  FlutterError.onError = (details) {
    debugPrint('🔴 [FLUTTER_ERROR] ${details.exceptionAsString()}');
    debugPrint(details.stack.toString());
  };

  debugPrint('🟢 [BOOT] Step 2 — SystemUIOverlayStyle');
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
    ),
  );
  // NOTE: SystemChrome.setPreferredOrientations() removed intentionally —
  // it causes a performTraversals: cancelAndRedraw loop on Realme/OPPO devices.
  // Portrait lock is enforced via android:screenOrientation in AndroidManifest.

  debugPrint('🟢 [BOOT] Step 3 — Firebase.initializeApp');
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      debugPrint('🟢 [BOOT] Step 3 — Firebase initialized fresh');
    } else {
      debugPrint('🟢 [BOOT] Step 3 — Firebase already initialized, reusing');
    }
  } on FirebaseException catch (e) {
    if (e.code == 'duplicate-app') {
      // Native Android Firebase instance already exists (hot restart scenario).
      // Safe to continue — the existing [DEFAULT] app is usable.
      debugPrint('🟢 [BOOT] Step 3 — Firebase duplicate-app caught, using existing instance');
    } else {
      debugPrint('🔴 [BOOT] Step 3 — Firebase error: ${e.code} ${e.message}');
      rethrow;
    }
  }

  debugPrint('🟢 [BOOT] Step 4 — NotificationService');
  final notifService = NotificationService();
  await notifService.init();
  await notifService.handleAppLaunchDetails();

  debugPrint('🟢 [BOOT] Step 5 — FCM background handler');
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  debugPrint('🟢 [BOOT] Step 6 — runApp');
  runApp(const ProviderScope(child: TriVitaApp()));
}

class TriVitaApp extends ConsumerWidget {
  const TriVitaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    debugPrint('🟢 [APP] TriVitaApp.build called');
    final isDark = ref.watch(themeProvider);

    // Initialization already handled in main() boot sequence for robustness.

    return MaterialApp(
      title: 'TriVita',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      builder: (context, child) {
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor:           Colors.transparent,
            statusBarIconBrightness:  isDark ? Brightness.light : Brightness.dark,
            statusBarBrightness:      isDark ? Brightness.dark  : Brightness.light,
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const AuthGuard(),
    );
  }
}