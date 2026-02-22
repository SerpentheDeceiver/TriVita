import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'notification_prefs_provider.dart';

final themeProvider = Provider<bool>((ref) {
  final prefsAsync = ref.watch(notificationPrefsProvider);
  return prefsAsync.when(
    data: (p) => p.darkMode,
    loading: () => false,
    error: (_, __) => false,
  );
});
