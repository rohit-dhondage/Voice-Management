import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_env.dart';
import '../session/session_controller.dart';
import 'api_response.dart';
import 'token_storage.dart';

/// Paths that MUST bypass the 401 refresh interceptor to avoid retry loops.
const Set<String> _authBypassPaths = <String>{
  '/app/config',
  '/auth/otp/request',
  '/auth/otp/verify',
  '/auth/login',
  '/auth/refresh',
  '/registrations/options',
  '/registrations/devotees',
};

/// Returns `true` when [path] should bypass Bearer refresh logic.
bool shouldBypassAuthRefresh(String path) {
  final normalized = path.startsWith('/') ? path : '/$path';
  for (final bypass in _authBypassPaths) {
    if (normalized == bypass || normalized.endsWith(bypass)) {
      return true;
    }
  }
  return false;
}

/// Callback signature invoked by [AuthRefreshInterceptor] when `POST /auth/refresh`
/// runs (allows unit tests to verify single-flight behavior cleanly).
typedef RefreshTokensCallback = Future<StoredTokens?> Function(
  String refreshToken,
);

/// Dio interceptor enforcing:
/// - Attaches `Authorization: Bearer <accessToken>` on non-public requests.
/// - Skips `401` refresh logic for auth/public endpoints (`_authBypassPaths`).
/// - Performs **single-flight** token refresh on `401`: concurrent 401s await
///   the same refresh call, persist the rotated tokens, and retry once.
/// - Logs the user out **only** when token refresh fails. A `403` never logs
///   out (critical for limited-token `PENDING_APPROVAL`/`REJECTED` users).
class AuthRefreshInterceptor extends Interceptor {
  AuthRefreshInterceptor({
    required this._dio,
    required this._tokenStorage,
    required this._refreshTokens,
    required this._onSessionExpired,
  });

  static const String retriedExtraKey = 'retriedAfterRefresh';

  final Dio _dio;
  final TokenStorage _tokenStorage;
  final RefreshTokensCallback _refreshTokens;
  final void Function() _onSessionExpired;

  Future<StoredTokens?>? _inFlightRefresh;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!shouldBypassAuthRefresh(options.path) &&
        !options.headers.containsKey('Authorization')) {
      final tokens = await _tokenStorage.readTokens();
      if (tokens != null && tokens.accessToken.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer ${tokens.accessToken}';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final status = err.response?.statusCode;
    final options = err.requestOptions;

    // Never refresh or log out on 403 (e.g. limited-token users or RBAC denials).
    if (status != 401 ||
        shouldBypassAuthRefresh(options.path) ||
        options.extra[retriedExtraKey] == true) {
      handler.next(err);
      return;
    }

    final currentTokens = await _tokenStorage.readTokens();
    if (currentTokens == null || currentTokens.refreshToken.isEmpty) {
      _onSessionExpired();
      handler.next(err);
      return;
    }

    final refreshed = await _runSingleFlightRefresh(currentTokens.refreshToken);
    if (refreshed == null) {
      await _tokenStorage.clearTokens();
      _onSessionExpired();
      handler.next(err);
      return;
    }

    await _tokenStorage.saveTokens(
      accessToken: refreshed.accessToken,
      refreshToken: refreshed.refreshToken,
    );

    final retryOptions = options.copyWith(
      headers: <String, dynamic>{
        ...options.headers,
        'Authorization': 'Bearer ${refreshed.accessToken}',
      },
      extra: <String, dynamic>{
        ...options.extra,
        retriedExtraKey: true,
      },
    );

    try {
      final response = await _dio.fetch<dynamic>(retryOptions);
      handler.resolve(response);
    } on DioException catch (retryErr) {
      handler.next(retryErr);
    }
  }

  Future<StoredTokens?> _runSingleFlightRefresh(String refreshToken) {
    final existing = _inFlightRefresh;
    if (existing != null) return existing;

    final future = _refreshTokens(refreshToken).whenComplete(() {
      _inFlightRefresh = null;
    });
    _inFlightRefresh = future;
    return future;
  }
}

/// Creates a configured [Dio] client targeting [baseUrl].
Dio createAppDio({
  required String baseUrl,
  required TokenStorage tokenStorage,
  required void Function() onSessionExpired,
  RefreshTokensCallback? customRefresh,
}) {
  final baseOptions = BaseOptions(
    baseUrl: baseUrl,
    // Render free-tier cold starts can take 30-50s after sleeping.
    connectTimeout: const Duration(seconds: 60),
    receiveTimeout: const Duration(seconds: 60),
    sendTimeout: const Duration(seconds: 60),
    headers: const <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    },
  );

  final dio = Dio(baseOptions);
  // Dedicated bare client for /auth/refresh so refresh never recurses into interceptor.
  final refreshDio = Dio(baseOptions);

  Future<StoredTokens?> defaultRefresh(String refreshToken) async {
    try {
      final response = await refreshDio.post<Map<String, dynamic>>(
        '/auth/refresh',
        data: <String, dynamic>{'refreshToken': refreshToken},
      );
      final body = response.data;
      if (body == null) return null;
      final wrapped = ApiResponse<Map<String, dynamic>>.fromJson(
        body,
        (raw) => raw as Map<String, dynamic>,
      );
      final access = wrapped.data['accessToken'] as String?;
      final rotatedRefresh = wrapped.data['refreshToken'] as String?;
      if (access == null || rotatedRefresh == null) return null;
      return StoredTokens(accessToken: access, refreshToken: rotatedRefresh);
    } catch (_) {
      return null;
    }
  }

  dio.interceptors.add(
    AuthRefreshInterceptor(
      dio: dio,
      tokenStorage: tokenStorage,
      refreshTokens: customRefresh ?? defaultRefresh,
      onSessionExpired: onSessionExpired,
    ),
  );

  if (kDebugMode) {
    dio.interceptors.add(_SafeDebugHttpLogger());
  }

  return dio;
}

/// Debug-only HTTP logger that NEVER prints Authorization headers, OTP codes,
/// passwords, or refresh/verification tokens.
class _SafeDebugHttpLogger extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    debugPrint('[HTTP →] ${options.method} ${options.uri}');
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    debugPrint(
      '[HTTP ←] ${response.statusCode} '
      '${response.requestOptions.method} ${response.requestOptions.uri}',
    );
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    debugPrint(
      '[HTTP ✗] ${err.response?.statusCode ?? err.type.name} '
      '${err.requestOptions.method} ${err.requestOptions.uri} '
      'body=${err.response?.data}',
    );
    handler.next(err);
  }
}

final dioProvider = Provider<Dio>((ref) {
  final tokenStorage = ref.watch(tokenStorageProvider);
  return createAppDio(
    baseUrl: AppEnv.apiBaseUrl,
    tokenStorage: tokenStorage,
    onSessionExpired: () {
      ref.read(sessionControllerProvider.notifier).signOut();
    },
  );
});
