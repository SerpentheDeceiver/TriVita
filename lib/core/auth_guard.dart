import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../navigation/main_navigation.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/setup/setup_screen.dart';
import '../providers/auth_provider.dart';
import '../providers/user_provider.dart';
import '../providers/daily_log_provider.dart';
import '../services/fcm_service.dart';

class AuthGuard extends ConsumerStatefulWidget {
  const AuthGuard({super.key});

  @override
  ConsumerState<AuthGuard> createState() => _AuthGuardState();
}

class _AuthGuardState extends ConsumerState<AuthGuard> {
  static const _tag = '🔐 [AuthGuard]';

  /// Cached future so that rebuilds don't re-trigger loadUser.
  Future<bool>? _loadUserFuture;

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);

    return authState.when(
      data: (user) {
        if (user != null) {
          print('$_tag ✅ Auth stream: user signed in  email=${user.email}  uid=${user.uid}');

          final userProfile = ref.watch(userProfileProvider);
          print('$_tag    userProfile in state: ${userProfile == null ? "null — need to load" : "loaded (${userProfile.name})"}');

          if (userProfile == null) {
            if (_loadUserFuture == null) {
              print('$_tag    🔍 Profile not in state — calling loadUser + fetchToday in parallel (uid=${user.uid})');
              
              _loadUserFuture = ref
                  .read(userProfileProvider.notifier)
                  .loadUser(user.uid);

              // fetchToday must be wrapped in a microtask because DailyLogNotifier
              // sets its state to 'loading' immediately, which isn't allowed during build.
              Future.microtask(() {
                if (mounted) {
                  ref.read(dailyLogProvider.notifier).fetchToday();
                }
              });
            }

            return FutureBuilder<bool>(
              future: _loadUserFuture,
              builder: (context, snapshot) {
                print('$_tag    FutureBuilder state: ${snapshot.connectionState}  '
                    'hasData=${snapshot.hasData}  data=${snapshot.data}  '
                    'hasError=${snapshot.hasError}  error=${snapshot.error}');

                if (snapshot.connectionState == ConnectionState.waiting) {
                  print('$_tag    ⏳ Waiting for loadUser to complete...');
                  return const Scaffold(
                    body: Center(
                      child: CircularProgressIndicator(color: Color(0xFF2E7D32)),
                    ),
                  );
                }

                if (snapshot.hasData && snapshot.data == true) {
                  print('$_tag ✅ Profile loaded — initializing FCM & routing to MainNavigation');
                  // Kick off FCM registration (non-awaited)
                  Future.microtask(() => FcmService.initAndRegister(user.uid));
                  return const MainNavigation();
                } else {
                  print('$_tag ⚠️  Profile NOT found (loadUser returned false/error) — routing to SetupScreen');
                  if (snapshot.hasError) {
                    print('$_tag    FutureBuilder error: ${snapshot.error}');
                  }
                  return const SetupScreen();
                }
              },
            );
          } else {
            _loadUserFuture = null;
            print('$_tag ✅ Profile already in state (${userProfile.name}) — checking FCM & routing to MainNavigation');
            Future.microtask(() => FcmService.initAndRegister(user.uid));
            return const MainNavigation();
          }
        } else {
          _loadUserFuture = null;
          print('$_tag ⚠️  Auth stream: no user — routing to OnboardingScreen');
          return const OnboardingScreen();
        }
      },
      loading: () {
        print('$_tag ⏳ Auth stream loading...');
        return const Scaffold(
          body: Center(
            child: CircularProgressIndicator(color: Color(0xFF2E7D32)),
          ),
        );
      },
      error: (error, stack) {
        print('$_tag ❌ Auth stream error: $error\n$stack');
        return const OnboardingScreen();
      },
    );
  }
}
