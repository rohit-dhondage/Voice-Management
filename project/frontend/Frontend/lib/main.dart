import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/config/app_env.dart';
import 'core/router/app_router.dart';
import 'core/router/app_routes.dart';
import 'core/session/session_controller.dart';
import 'core/session/session_models.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_mode_provider.dart';
import 'features/notifications/data/fcm_service.dart';
import 'features/notifications/presentation/notifications_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: SadhnaTrackerApp()));
}

class SadhnaTrackerApp extends ConsumerWidget {
  const SadhnaTrackerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeProvider);

    // Wire safe FCM lifecycle when running against the real backend.
    ref.listen<AuthSessionState>(sessionControllerProvider, (previous, next) {
      if (AppEnv.useMock) return;
      final fcm = ref.read(fcmServiceProvider);
      if (next is AuthenticatedSession && next.user.isActive) {
        final wasActive =
            previous is AuthenticatedSession && previous.user.isActive;
        if (!wasActive) {
          unawaited(
            fcm.setupAndRegisterToken(
              onForegroundMessage: (_) {
                unawaited(
                  ref.read(notificationsControllerProvider.notifier).refresh(),
                );
              },
              onNotificationTap: (_) {
                router.push(AppRoutes.notificationsPath);
              },
            ),
          );
        }
      } else if (next is UnauthenticatedSession &&
          previous is AuthenticatedSession) {
        unawaited(fcm.unregisterCurrentToken());
      }
    });

    return MaterialApp.router(
      title: 'VOICE Sadhana Tracker',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
