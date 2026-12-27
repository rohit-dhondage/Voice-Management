import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadhna_tracker/core/network/app_failure.dart';
import 'package:sadhna_tracker/core/session/session_controller.dart';
import 'package:sadhna_tracker/core/theme/app_theme.dart';
import 'package:sadhna_tracker/features/counsellor/data/counsellor_repository.dart';
import 'package:sadhna_tracker/features/counsellor/domain/counsellor_models.dart';
import 'package:sadhna_tracker/features/profile/data/mock_profile_repository.dart';
import 'package:sadhna_tracker/features/profile/data/profile_repository.dart';
import 'package:sadhna_tracker/features/profile/presentation/profile_screen.dart';
import 'package:sadhna_tracker/features/users/data/user_repository.dart';
import 'package:sadhna_tracker/features/users/domain/user_models.dart';
import 'package:sadhna_tracker/shared/models/decision_request.dart';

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
  group('Users v0.4.0 models & repositories', () {
    test('ApiUserProfile handles nullable email, group, counsellor & flags',
        () {
      final profile = ApiUserProfile.fromJson(<String, dynamic>{
        'id': 'u-1',
        'uniqueId': 'GGD-00007',
        'fullName': 'IM User',
        'email': null,
        'mobileNumber': '+919876543212',
        'role': 'DEVOTEE',
        'isIm': true,
        'onBreak': true,
        'dailySadhanaReminderEnabled': false,
        'centre': <String, dynamic>{'id': 'c-1', 'name': 'GGD VOICE'},
        'group': null,
        'counsellor': null,
        'residenceStatus': 'ACTIVE_RESIDENT',
        'accountStatus': 'ACTIVE',
        'createdAt': '2026-12-25T08:00:00Z',
      });

      expect(profile.email, isNull);
      expect(profile.group, isNull);
      expect(profile.counsellor, isNull);
      expect(profile.isIm, isTrue);
      expect(profile.onBreak, isTrue);
      expect(profile.dailySadhanaReminderEnabled, isFalse);
    });

    test('DioUserRepository updates notification settings & uploads photo',
        () async {
      final dio = Dio(BaseOptions(baseUrl: 'http://10.0.2.2:8080/api/v1'));
      dio.httpClientAdapter = _FakeAdapter((options) async {
        if (options.path == '/users/me/notification-settings') {
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":{"dailySadhanaReminderEnabled":false},"meta":null}',
            200,
            headers: <String, List<String>>{
              Headers.contentTypeHeader: <String>['application/json'],
            },
          );
        }
        return ResponseBody.fromString(
          '{"success":true,"message":"OK","data":{"profilePhotoUrl":"https://cdn.example/u.webp"},"meta":null}',
          200,
          headers: <String, List<String>>{
            Headers.contentTypeHeader: <String>['application/json'],
          },
        );
      });

      final repo = DioUserRepository(dio);
      final settingsRes = await repo.updateNotificationSettings(
        const NotificationSettingsPayload(dailySadhanaReminderEnabled: false),
      );
      expect(
        (settingsRes as UserSuccess<NotificationSettingsPayload>)
            .value
            .dailySadhanaReminderEnabled,
        isFalse,
      );

      final photoRes = await repo.uploadProfilePhoto(
        bytes: Uint8List.fromList(<int>[1, 2, 3]),
        filename: 'u.webp',
        contentType: 'image/webp',
      );
      expect(
        (photoRes as UserSuccess<String>).value,
        'https://cdn.example/u.webp',
      );
    });
  });

  group('Counsellor v0.4.0 models & repositories', () {
    test('enforces mandatory reject reason and gates x-proposed endpoints',
        () async {
      final repo = MockCounsellorRepository();
      final createdRes = await repo.createChangeRequest(
        requestedCounsellorId: 'preacher-2',
        reason: 'Prefer closer counsellor',
      );
      final created =
          (createdRes as CounsellorSuccess<ApiCounsellorChangeRequest>).value;
      expect(created.status, 'PENDING');

      // Missing reason on REJECT fails validation.
      final badReject = await repo.decideChangeRequest(
        created.id,
        const DecisionRequestDto(decision: DecisionAction.reject, reason: ' '),
      );
      expect(badReject, isA<CounsellorError<ApiCounsellorChangeRequest>>());
      expect(
        (badReject as CounsellorError<ApiCounsellorChangeRequest>).failure,
        isA<ValidationFailure>(),
      );

      // Valid reject succeeds.
      final okReject = await repo.decideChangeRequest(
        created.id,
        const DecisionRequestDto(
          decision: DecisionAction.reject,
          reason: 'Please discuss in person first.',
        ),
      );
      expect(
        (okReject as CounsellorSuccess<ApiCounsellorChangeRequest>)
            .value
            .status,
        'REJECTED',
      );

      // x-proposed pending queue returns empty when feature flag is off.
      final pending = await repo.fetchPendingForReview();
      expect(
        (pending as CounsellorSuccess<List<ApiCounsellorChangeRequest>>).value,
        isEmpty,
      );
    });

    test('DioCounsellorRepository posts decision payload', () async {
      String? capturedPath;
      final dio = Dio(BaseOptions(baseUrl: 'http://10.0.2.2:8080/api/v1'));
      dio.httpClientAdapter = _FakeAdapter((options) async {
        capturedPath = options.path;
        return ResponseBody.fromString(
          '{"success":true,"message":"OK","data":{"id":"ccr-1","devoteeId":"u-1","currentCounsellorId":"p-1","requestedCounsellorId":"p-2","status":"APPROVED","createdAt":"2026-12-25T08:00:00Z"},"meta":null}',
          200,
          headers: <String, List<String>>{
            Headers.contentTypeHeader: <String>['application/json'],
          },
        );
      });

      final repo = DioCounsellorRepository(dio);
      final res = await repo.decideChangeRequest(
        'ccr-1',
        const DecisionRequestDto(decision: DecisionAction.approve),
      );
      expect(capturedPath, '/counsellor-change-requests/ccr-1/decision');
      expect(
        (res as CounsellorSuccess<ApiCounsellorChangeRequest>).value.status,
        'APPROVED',
      );
    });
  });

  group('ProfileScreen Daily 9 PM reminder toggle', () {
    testWidgets('toggles Daily 9 PM IST Sadhana Reminder on 320 dp',
        (tester) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final container = ProviderContainer(
        overrides: [
          profileRepositoryProvider.overrideWithValue(
            MockProfileRepository(simulatedDelay: Duration.zero),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.read(sessionControllerProvider.notifier).useMockDevotee();

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.dark,
            home: const Scaffold(body: ProfileScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final toggle = find.text('Daily 9 PM IST Sadhana Reminder');
      expect(toggle, findsOneWidget);
      await tester.ensureVisible(toggle);
      await tester.tap(toggle);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  });
}
