import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sadhna_tracker/features/notifications/data/dio_notification_repository.dart';
import 'package:sadhna_tracker/features/notifications/data/fcm_service.dart';
import 'package:sadhna_tracker/features/notifications/data/mock_notification_repository.dart';
import 'package:sadhna_tracker/features/notifications/data/notification_dtos.dart';
import 'package:sadhna_tracker/features/notifications/domain/notification_models.dart';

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
  ) =>
      _handler(options);
}

void main() {
  group('DioNotificationRepository v0.4.0', () {
    test('calls all notification and FCM token endpoints with mandatory field', () async {
      final calls = <String>[];
      Map<String, dynamic>? lastRegisterBody;
      Map<String, dynamic>? lastDeleteBody;

      const jsonHeaders = <String, List<String>>{
        Headers.contentTypeHeader: <String>['application/json'],
      };

      final dio = Dio(BaseOptions(baseUrl: 'http://10.0.2.2:8080/api/v1'));
      dio.httpClientAdapter = _FakeAdapter((options) async {
        calls.add('${options.method} ${options.path}');
        switch ('${options.method} ${options.path}') {
          case 'GET /notifications':
            return ResponseBody.fromString(
              '{"success":true,"message":"OK","data":[{"id":"n1","title":"Lock Alert","body":"Closes Tue 12:00 AM IST","type":"SADHANA_DEADLINE","read":false,"mandatory":true,"createdAt":"2026-12-25T10:00:00Z"}],"meta":{"page":0,"size":20,"totalElements":1,"totalPages":1}}',
              200,
              headers: jsonHeaders,
            );
          case 'GET /notifications/unread-count':
            return ResponseBody.fromString(
              '{"success":true,"message":"OK","data":{"unreadCount":4},"meta":null}',
              200,
              headers: jsonHeaders,
            );
          case 'PATCH /notifications/n1/read':
            return ResponseBody.fromString(
              '{"success":true,"message":"OK","data":{"id":"n1","title":"Lock Alert","body":"Closes Tue 12:00 AM IST","type":"SADHANA_DEADLINE","read":true,"mandatory":true,"createdAt":"2026-12-25T10:00:00Z"},"meta":null}',
              200,
              headers: jsonHeaders,
            );
          case 'PATCH /notifications/read-all':
            return ResponseBody.fromString(
              '{"success":true,"message":"OK","data":null,"meta":null}',
              200,
              headers: jsonHeaders,
            );
          case 'POST /devices/fcm-token':
            lastRegisterBody = options.data as Map<String, dynamic>;
            return ResponseBody.fromString(
              '{"success":true,"message":"OK","data":null,"meta":null}',
              200,
              headers: jsonHeaders,
            );
          case 'DELETE /devices/fcm-token':
            lastDeleteBody = options.data as Map<String, dynamic>;
            return ResponseBody.fromString('', 204);
          default:
            throw StateError('Unexpected call: ${options.method} ${options.path}');
        }
      });

      final repo = DioNotificationRepository(dio);

      final pageRes = await repo.fetchNotifications(page: 0, size: 20);
      expect(pageRes, isA<NotificationSuccess<NotificationPage>>());
      final page = (pageRes as NotificationSuccess<NotificationPage>).value;
      expect(page.items.single.mandatory, isTrue);
      expect(page.items.single.read, isFalse);

      final unreadRes = await repo.fetchUnreadCount();
      expect((unreadRes as NotificationSuccess<int>).value, 4);

      final readOneRes = await repo.markAsRead('n1');
      expect(
        (readOneRes as NotificationSuccess<NotificationItem>).value.read,
        isTrue,
      );

      final readAllRes = await repo.markAllAsRead();
      expect(readAllRes, isA<NotificationSuccess<void>>());

      final regRes = await repo.registerFcmToken(
        const FcmTokenRequestDto(
          token: 'device-token-123',
          platform: DevicePlatform.android,
        ),
      );
      expect(regRes, isA<NotificationSuccess<void>>());
      expect(lastRegisterBody, <String, dynamic>{
        'token': 'device-token-123',
        'platform': 'ANDROID',
      });

      final delRes = await repo.deleteFcmToken(
        const FcmTokenDeleteRequestDto(token: 'device-token-123'),
      );
      expect(delRes, isA<NotificationSuccess<void>>());
      expect(lastDeleteBody, <String, dynamic>{'token': 'device-token-123'});

      expect(calls, <String>[
        'GET /notifications',
        'GET /notifications/unread-count',
        'PATCH /notifications/n1/read',
        'PATCH /notifications/read-all',
        'POST /devices/fcm-token',
        'DELETE /devices/fcm-token',
      ]);
    });
  });

  group('FcmService safety', () {
    test('skips initialization and logs clearly in mock mode', () async {
      final logs = <String>[];
      var initCalled = false;
      final service = FcmService(
        repository: MockNotificationRepository(simulatedDelay: Duration.zero),
        useMock: true,
        initializeAppOverride: () async => initCalled = true,
        logger: logs.add,
      );

      final ready = await service.safeInitializeFirebase();
      expect(ready, isFalse);
      expect(initCalled, isFalse);
      expect(service.isInitialized, isFalse);
      expect(logs.single, contains('mock mode'));
    });

    test('never crashes when Firebase is not configured (no google-services.json)', () async {
      final logs = <String>[];
      final service = FcmService(
        repository: MockNotificationRepository(simulatedDelay: Duration.zero),
        useMock: false,
        initializeAppOverride: () async {
          throw Exception('google-services.json missing');
        },
        logger: logs.add,
      );

      final ready = await service.safeInitializeFirebase();
      expect(ready, isFalse);
      expect(service.isInitialized, isFalse);
      expect(logs.single, contains('not configured'));

      // setupAndRegisterToken must also return gracefully without throwing.
      await service.setupAndRegisterToken();
      expect(service.currentToken, isNull);
    });
  });
}
