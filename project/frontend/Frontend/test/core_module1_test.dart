import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sadhna_tracker/core/config/app_config_models.dart';
import 'package:sadhna_tracker/core/network/app_failure.dart';
import 'package:sadhna_tracker/core/network/dio_client.dart';
import 'package:sadhna_tracker/core/network/token_storage.dart';
import 'package:sadhna_tracker/core/router/app_router.dart';
import 'package:sadhna_tracker/core/router/app_routes.dart';
import 'package:sadhna_tracker/core/session/session_models.dart';
import 'package:sadhna_tracker/core/utils/server_clock.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this._handler);

  final Future<ResponseBody> Function(RequestOptions options) _handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return _handler(options);
  }
}

void main() {
  group('AppConfig & version gate', () {
    test('deserializes AppConfig JSON and compares semantic versions', () {
      final cfg = AppConfig.fromJson(<String, dynamic>{
        'serverTimeUtc': '2026-12-25T07:30:00Z',
        'minimumAppVersion': '1.2.0',
        'maintenanceMode': false,
      });

      expect(cfg.serverTimeUtc.toUtc(), DateTime.utc(2026, 12, 25, 7, 30));
      expect(cfg.minimumAppVersion, '1.2.0');
      expect(cfg.maintenanceMode, isFalse);

      expect(isVersionBelowMinimum('0.9.9', '1.0.0'), isTrue);
      expect(isVersionBelowMinimum('1.1.9', '1.2.0'), isTrue);
      expect(isVersionBelowMinimum('1.2.0', '1.2.0'), isFalse);
      expect(isVersionBelowMinimum('1.3.0', '1.2.0'), isFalse);
      expect(isVersionBelowMinimum('1.2.0+5', '1.2.0'), isFalse);
    });

    test('router redirects to maintenance and update-required gates', () {
      const session = UnauthenticatedSession();
      expect(
        computeAppRedirect(
          session: session,
          location: AppRoutes.loginPath,
          maintenanceMode: true,
        ),
        AppRoutes.maintenancePath,
      );
      expect(
        computeAppRedirect(
          session: session,
          location: AppRoutes.loginPath,
          updateRequired: true,
        ),
        AppRoutes.updateRequiredPath,
      );
      expect(
        computeAppRedirect(
          session: session,
          location: AppRoutes.maintenancePath,
          maintenanceMode: false,
          updateRequired: false,
        ),
        AppRoutes.loginPath,
      );
    });
  });

  group('ServerClock', () {
    test('calibrates UTC time using serverTimeUtc offset', () {
      final device = DateTime.utc(2026, 12, 25, 10, 0);
      final server = DateTime.utc(2026, 12, 25, 10, 5);
      final clock = ServerClock.calibratedTo(
        server,
        deviceNowUtc: () => device,
      );
      expect(clock.nowUtc(), DateTime.utc(2026, 12, 25, 10, 5));
    });
  });

  group('AppFailure Retry-After & DioException mapping', () {
    test('parses integer Retry-After on 429 ProblemDetail', () {
      final dioErr = DioException(
        requestOptions: RequestOptions(path: '/auth/otp/request'),
        response: Response<Map<String, dynamic>>(
          requestOptions: RequestOptions(path: '/auth/otp/request'),
          statusCode: 429,
          headers: Headers.fromMap(<String, List<String>>{
            'retry-after': <String>['42'],
          }),
          data: <String, dynamic>{
            'type': 'about:blank',
            'title': 'Too Many Requests',
            'status': 429,
            'detail': 'Wait before retrying.',
            'code': 'RATE_LIMIT_EXCEEDED',
          },
        ),
        type: DioExceptionType.badResponse,
      );

      final failure = AppFailure.fromDioException(dioErr);
      expect(failure, isA<RateLimitFailure>());
      expect((failure as RateLimitFailure).retryAfterSeconds, 42);
    });
  });

  group('AuthRefreshInterceptor', () {
    test('auth endpoints bypass 401 refresh interceptor', () {
      expect(shouldBypassAuthRefresh('/auth/otp/request'), isTrue);
      expect(shouldBypassAuthRefresh('/auth/otp/verify'), isTrue);
      expect(shouldBypassAuthRefresh('/auth/login'), isTrue);
      expect(shouldBypassAuthRefresh('/auth/refresh'), isTrue);
      expect(shouldBypassAuthRefresh('/app/config'), isTrue);
      expect(shouldBypassAuthRefresh('/users/me'), isFalse);
      expect(shouldBypassAuthRefresh('/sadhana/me/current-week'), isFalse);
    });

    test('concurrent 401s trigger single-flight refresh and retry once',
        () async {
      final storage = InMemoryTokenStorage();
      await storage.saveTokens(
        accessToken: 'expired-access',
        refreshToken: 'old-refresh',
      );
      var refreshCalls = 0;
      var loggedOut = false;

      final dio = createAppDio(
        baseUrl: 'http://10.0.2.2:8080/api/v1',
        tokenStorage: storage,
        onSessionExpired: () => loggedOut = true,
        customRefresh: (refreshToken) async {
          refreshCalls++;
          await Future<void>.delayed(const Duration(milliseconds: 25));
          return const StoredTokens(
            accessToken: 'fresh-access',
            refreshToken: 'rotated-refresh',
          );
        },
      );

      dio.httpClientAdapter = _FakeAdapter((options) async {
        final auth = options.headers['Authorization'];
        if (auth == 'Bearer fresh-access') {
          return ResponseBody.fromString(
            '{"ok":true}',
            200,
            headers: <String, List<String>>{
              Headers.contentTypeHeader: <String>['application/json'],
            },
          );
        }
        return ResponseBody.fromString(
          '{"type":"about:blank","title":"Unauthorized","status":401,"detail":"Expired"}',
          401,
          headers: <String, List<String>>{
            Headers.contentTypeHeader: <String>['application/problem+json'],
          },
        );
      });

      final responses = await Future.wait<Response<dynamic>>([
        dio.get<dynamic>('/users/me'),
        dio.get<dynamic>('/sadhana/me/current-week'),
      ]);

      expect(refreshCalls, 1);
      expect(loggedOut, isFalse);
      expect(responses[0].statusCode, 200);
      expect(responses[1].statusCode, 200);
      final saved = await storage.readTokens();
      expect(saved?.accessToken, 'fresh-access');
      expect(saved?.refreshToken, 'rotated-refresh');
    });

    test('403 never refreshes or logs out (limited-token safety)', () async {
      final storage = InMemoryTokenStorage();
      await storage.saveTokens(
        accessToken: 'limited-access',
        refreshToken: 'limited-refresh',
      );
      var refreshCalls = 0;
      var loggedOut = false;

      final dio = createAppDio(
        baseUrl: 'http://10.0.2.2:8080/api/v1',
        tokenStorage: storage,
        onSessionExpired: () => loggedOut = true,
        customRefresh: (_) async {
          refreshCalls++;
          return null;
        },
      );

      dio.httpClientAdapter = _FakeAdapter((_) async {
        return ResponseBody.fromString(
          '{"type":"about:blank","title":"Forbidden","status":403,"detail":"Limited token"}',
          403,
          headers: <String, List<String>>{
            Headers.contentTypeHeader: <String>['application/problem+json'],
          },
        );
      });

      await expectLater(
        () => dio.get<dynamic>('/sadhana/me/current-week'),
        throwsA(isA<DioException>()),
      );
      expect(refreshCalls, 0);
      expect(loggedOut, isFalse);
      expect(await storage.readTokens(), isNotNull);
    });

    test('failed refresh clears tokens and triggers logout once', () async {
      final storage = InMemoryTokenStorage();
      await storage.saveTokens(
        accessToken: 'expired-access',
        refreshToken: 'revoked-refresh',
      );
      var loggedOut = false;

      final dio = createAppDio(
        baseUrl: 'http://10.0.2.2:8080/api/v1',
        tokenStorage: storage,
        onSessionExpired: () => loggedOut = true,
        customRefresh: (_) async => null,
      );

      dio.httpClientAdapter = _FakeAdapter((_) async {
        return ResponseBody.fromString(
          '{"type":"about:blank","title":"Unauthorized","status":401,"detail":"Expired"}',
          401,
          headers: <String, List<String>>{
            Headers.contentTypeHeader: <String>['application/problem+json'],
          },
        );
      });

      await expectLater(
        () => dio.get<dynamic>('/users/me'),
        throwsA(isA<DioException>()),
      );
      expect(loggedOut, isTrue);
      expect(await storage.readTokens(), isNull);
    });
  });
}
