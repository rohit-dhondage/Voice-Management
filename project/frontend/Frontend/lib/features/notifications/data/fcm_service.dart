import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_env.dart';
import '../domain/notification_models.dart';
import 'notification_dtos.dart';
import 'notification_repository.dart';

/// Top-level background handler required by `firebase_messaging`.
///
/// Safely initializes Firebase if needed and ignores errors when Firebase
/// config (`google-services.json` / `GoogleService-Info.plist`) is absent.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
    debugPrint(
      '[FCM] Background message received: ${message.messageId ?? 'unknown'}',
    );
  } catch (err) {
    debugPrint('[FCM] Background handler skipped (Firebase unavailable): $err');
  }
}

/// Safe wrapper around `firebase_core` and `firebase_messaging`.
///
/// Guarantees the app **never crashes** when Firebase is not yet configured
/// (e.g. missing `google-services.json` / `GoogleService-Info.plist`) and
/// completely skips FCM when running in mock mode (`USE_MOCK=true`).
class FcmService {
  FcmService({
    required this._repository,
    bool? useMock,
    this._initializeAppOverride,
    void Function(String message)? logger,
  })  : _useMock = useMock ?? AppEnv.useMock,
        _logger = logger ?? debugPrint;

  final NotificationRepository _repository;
  final bool _useMock;
  final Future<void> Function()? _initializeAppOverride;
  final void Function(String message) _logger;

  bool _isInitialized = false;
  bool _listenersAttached = false;
  String? _currentToken;

  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<RemoteMessage>? _foregroundSub;
  StreamSubscription<RemoteMessage>? _openedAppSub;

  bool get isInitialized => _isInitialized;
  String? get currentToken => _currentToken;

  /// Detects the `DevicePlatform` enum expected by `POST /devices/fcm-token`.
  static DevicePlatform get currentPlatform {
    if (kIsWeb) return DevicePlatform.web;
    return switch (defaultTargetPlatform) {
      TargetPlatform.iOS || TargetPlatform.macOS => DevicePlatform.ios,
      _ => DevicePlatform.android,
    };
  }

  /// Safely initializes Firebase once. Returns `true` if Firebase is ready,
  /// `false` if skipped (mock mode) or unavailable (missing config files).
  Future<bool> safeInitializeFirebase() async {
    if (_useMock) {
      _logger('[FCM] Skipped initialization: running in mock mode (USE_MOCK=true).');
      return false;
    }
    if (_isInitialized) return true;

    try {
      if (_initializeAppOverride != null) {
        await _initializeAppOverride();
      } else {
        if (Firebase.apps.isEmpty) {
          await Firebase.initializeApp();
        }
        FirebaseMessaging.onBackgroundMessage(
          firebaseMessagingBackgroundHandler,
        );
      }
      _isInitialized = true;
      _logger('[FCM] Firebase initialized successfully.');
      return true;
    } catch (err) {
      _isInitialized = false;
      _logger(
        '[FCM] Firebase not configured — push notifications disabled safely. '
        'Add google-services.json / GoogleService-Info.plist to enable FCM. '
        'Details: $err',
      );
      return false;
    }
  }

  /// Requests notification permission, registers the FCM token with
  /// `POST /devices/fcm-token`, and attaches foreground/background tap handlers.
  Future<void> setupAndRegisterToken({
    void Function(RemoteMessage message)? onForegroundMessage,
    void Function(RemoteMessage message)? onNotificationTap,
  }) async {
    final ready = await safeInitializeFirebase();
    if (!ready) return;

    try {
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission();
      _logger('[FCM] Authorization status: ${settings.authorizationStatus.name}');

      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        _logger('[FCM] Notification permission denied; skipping token registration.');
        return;
      }

      // TODO(contract): firebase_messaging 17.x deprecates getToken/onTokenRefresh
      // in favour of register()/onRegistered (FID). Confirm with backend whether
      // POST /devices/fcm-token expects a classic FCM token or Firebase
      // Installation ID before enabling FID registration in AndroidManifest.
      // ignore: deprecated_member_use
      final token = await messaging.getToken();
      if (token != null && token.isNotEmpty) {
        await _registerToken(token);
      }

      if (!_listenersAttached) {
        _listenersAttached = true;

        // ignore: deprecated_member_use
        _tokenRefreshSub = messaging.onTokenRefresh.listen((newToken) {
          unawaited(_registerToken(newToken));
        });

        _foregroundSub = FirebaseMessaging.onMessage.listen((message) {
          _logger(
            '[FCM] Foreground message: ${message.notification?.title ?? message.messageId}',
          );
          onForegroundMessage?.call(message);
        });

        _openedAppSub = FirebaseMessaging.onMessageOpenedApp.listen((message) {
          _logger('[FCM] Notification tapped (background): ${message.messageId}');
          onNotificationTap?.call(message);
        });

        final initialMessage = await messaging.getInitialMessage();
        if (initialMessage != null) {
          _logger(
            '[FCM] Notification tapped (terminated): ${initialMessage.messageId}',
          );
          onNotificationTap?.call(initialMessage);
        }
      }
    } catch (err) {
      _logger('[FCM] Failed to configure push messaging safely: $err');
    }
  }

  Future<void> _registerToken(String token) async {
    _currentToken = token;
    final res = await _repository.registerFcmToken(
      FcmTokenRequestDto(token: token, platform: currentPlatform),
    );
    switch (res) {
      case NotificationSuccess():
        _logger('[FCM] Registered device token with backend.');
      case NotificationError(:final failure):
        _logger('[FCM] Could not register token with backend: ${failure.message}');
    }
  }

  /// Removes the registered FCM token on sign-out via `DELETE /devices/fcm-token`.
  Future<void> unregisterCurrentToken() async {
    final token = _currentToken;
    if (_useMock || token == null || token.isEmpty) return;

    final res = await _repository.deleteFcmToken(
      FcmTokenDeleteRequestDto(token: token),
    );
    switch (res) {
      case NotificationSuccess():
        _currentToken = null;
        _logger('[FCM] Removed device token from backend.');
      case NotificationError(:final failure):
        _logger('[FCM] Could not remove token from backend: ${failure.message}');
    }
  }

  void dispose() {
    unawaited(_tokenRefreshSub?.cancel());
    unawaited(_foregroundSub?.cancel());
    unawaited(_openedAppSub?.cancel());
    _listenersAttached = false;
  }
}

final fcmServiceProvider = Provider<FcmService>((ref) {
  final service = FcmService(
    repository: ref.watch(notificationRepositoryProvider),
  );
  ref.onDispose(service.dispose);
  return service;
});
