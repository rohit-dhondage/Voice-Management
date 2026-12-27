import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sadhna_tracker/core/network/app_failure.dart';
import 'package:sadhna_tracker/core/network/token_storage.dart';
import 'package:sadhna_tracker/core/router/app_router.dart';
import 'package:sadhna_tracker/core/router/app_routes.dart';
import 'package:sadhna_tracker/core/session/session_controller.dart';
import 'package:sadhna_tracker/core/session/session_models.dart';
import 'package:sadhna_tracker/features/preacher/domain/preacher_models.dart';
import 'package:sadhna_tracker/features/auth/data/auth_dtos.dart';
import 'package:sadhna_tracker/features/auth/data/auth_repository.dart';
import 'package:sadhna_tracker/features/auth/data/dio_auth_repository.dart';
import 'package:sadhna_tracker/features/auth/data/mock_auth_repository.dart';
import 'package:sadhna_tracker/features/auth/domain/auth_models.dart';
import 'package:sadhna_tracker/features/auth/presentation/login_controller.dart';
import 'package:sadhna_tracker/features/centres/domain/centre_models.dart';
import 'package:sadhna_tracker/features/counsellor/domain/counsellor_models.dart';
import 'package:sadhna_tracker/features/groups/domain/group_models.dart';
import 'package:sadhna_tracker/features/registration/data/dio_registration_repository.dart';
import 'package:sadhna_tracker/features/registration/data/mock_registration_repository.dart';
import 'package:sadhna_tracker/features/registration/data/registration_repository.dart';
import 'package:sadhna_tracker/features/registration/domain/registration_models.dart';
import 'package:sadhna_tracker/features/registration/presentation/registration_controller.dart';
import 'package:sadhna_tracker/features/users/data/user_repository.dart';
import 'package:sadhna_tracker/features/users/domain/user_models.dart';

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
  group('DioAuthRepository', () {
    test('maps OTP 429 Retry-After, login tokens, and UserProfile role+isIm',
        () async {
      final dio = Dio(BaseOptions(baseUrl: 'http://10.0.2.2:8080/api/v1'));
      dio.httpClientAdapter = _FakeAdapter((options) async {
        if (options.path == '/auth/otp/request') {
          return ResponseBody.fromString(
            '{"type":"about:blank","title":"Too Many Requests","status":429,"detail":"Cooldown active"}',
            429,
            headers: <String, List<String>>{
              Headers.contentTypeHeader: <String>['application/problem+json'],
              'retry-after': <String>['33'],
            },
          );
        }
        if (options.path == '/auth/login') {
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":{"accessToken":"a1","refreshToken":"r1","tokenType":"Bearer","expiresAt":"2026-12-25T12:00:00Z"},"meta":null}',
            200,
            headers: <String, List<String>>{
              Headers.contentTypeHeader: <String>['application/json'],
            },
          );
        }
        if (options.path == '/users/me') {
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":{"id":"u1","uniqueId":"GGD-00007","fullName":"IM Devotee","role":"DEVOTEE","isIm":true,"onBreak":true,"dailySadhanaReminderEnabled":false,"accountStatus":"ACTIVE","residenceStatus":"ACTIVE_RESIDENT","centre":{"id":"c1","name":"GGD VOICE"},"group":null,"counsellor":null},"meta":null}',
            200,
            headers: <String, List<String>>{
              Headers.contentTypeHeader: <String>['application/json'],
            },
          );
        }
        return ResponseBody.fromString('{}', 404);
      });

      final repo = DioAuthRepository(dio);
      final otpRes = await repo.requestOtp(
        const OtpRequestDto(
          mobileNumber: '+919876543210',
          purpose: OtpPurpose.login,
        ),
      );
      final failure = (otpRes as AuthError<OtpRequestResult>).failure;
      expect(failure, isA<RateLimitFailure>());
      expect((failure as RateLimitFailure).retryAfterSeconds, 33);

      final loginRes = await repo.login(
        const LoginRequestDto(
          mobileNumber: '+919876543210',
          verificationToken: 'vt',
        ),
      );
      expect((loginRes as AuthSuccess<AuthTokens>).value.refreshToken, 'r1');

      final userRes = await repo.fetchCurrentUser(
        accessToken: 'a1',
        mobileNumber: '+919876543210',
      );
      final user = (userRes as AuthSuccess<SessionUser>).value;
      expect(user.role, UserRole.devotee);
      expect(user.isIm, isTrue);
      expect(user.onBreak, isTrue);
      expect(user.dailySadhanaReminderEnabled, isFalse);
      expect(user.groupName, '');
    });
  });

  group('DioRegistrationRepository & multipart photo upload', () {
    test('sends X-Verification-Token and validates size/type constraints',
        () async {
      String? capturedToken;
      final dio = Dio(BaseOptions(baseUrl: 'http://10.0.2.2:8080/api/v1'));
      dio.httpClientAdapter = _FakeAdapter((options) async {
        capturedToken = options.headers['X-Verification-Token'] as String?;
        return ResponseBody.fromString(
          '{"success":true,"message":"OK","data":{"profilePhotoUrl":"https://cdn.example/p.jpg"},"meta":null}',
          200,
          headers: <String, List<String>>{
            Headers.contentTypeHeader: <String>['application/json'],
          },
        );
      });

      final repo = DioRegistrationRepository(dio);
      final badType = await repo.uploadProfilePhoto(
        bytes: Uint8List.fromList(<int>[1, 2, 3]),
        filename: 'avatar.gif',
        contentType: 'image/gif',
      );
      expect(badType, isA<RegistrationError<String>>());

      final tooBig = await repo.uploadProfilePhoto(
        bytes: Uint8List(kMaxProfilePhotoBytes + 1),
        filename: 'big.jpg',
        contentType: 'image/jpeg',
      );
      expect(tooBig, isA<RegistrationError<String>>());

      final ok = await repo.uploadProfilePhoto(
        bytes: Uint8List.fromList(<int>[1, 2, 3]),
        filename: 'avatar.jpg',
        contentType: 'image/jpeg',
        verificationToken: 'vt-123',
      );
      expect(ok, isA<RegistrationSuccess<String>>());
      expect(capturedToken, 'vt-123');
    });

    test('MockRegistrationRepository enforces photo validation', () async {
      final repo = MockRegistrationRepository(simulatedDelay: Duration.zero);
      final res = await repo.uploadProfilePhoto(
        bytes: Uint8List.fromList(<int>[1, 2, 3]),
        filename: 'avatar.png',
        contentType: 'image/png',
      );
      expect(res, isA<RegistrationSuccess<String>>());
    });

    test('RegistrationController applies Retry-After countdown on 429',
        () async {
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(
            MockAuthRepository(simulatedDelay: Duration.zero),
          ),
        ],
      );
      addTearDown(container.dispose);

      final provider = registrationControllerProvider(false);
      final controller = container.read(provider.notifier);
      controller.updateMobileDigits('8888888888');
      await controller.requestRegistrationOtp();

      final state = container.read(provider);
      expect(state.resendSecondsRemaining, greaterThan(0));
      expect(state.generalError, isNotNull);
    });
  });

  group('Limited token /users/me & post-registration OTP login flow', () {
    test('LoginController keeps 403 fallback to PENDING_APPROVAL limited session',
        () async {
      final dio = Dio(BaseOptions(baseUrl: 'http://10.0.2.2:8080/api/v1'));
      dio.httpClientAdapter = _FakeAdapter((options) async {
        if (options.path == '/auth/otp/request') {
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":{"expiresAt":"2026-12-25T15:00:00Z","resendAfterSeconds":45},"meta":null}',
            200,
            headers: <String, List<String>>{
              Headers.contentTypeHeader: <String>['application/json'],
            },
          );
        }
        if (options.path == '/auth/otp/verify') {
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":{"verificationToken":"vt-login","expiresAt":"2026-12-25T15:00:00Z"},"meta":null}',
            200,
            headers: <String, List<String>>{
              Headers.contentTypeHeader: <String>['application/json'],
            },
          );
        }
        if (options.path == '/auth/login') {
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":{"accessToken":"limited-jwt","refreshToken":"limited-ref","tokenType":"Bearer","expiresAt":"2026-12-25T15:00:00Z"},"meta":null}',
            200,
            headers: <String, List<String>>{
              Headers.contentTypeHeader: <String>['application/json'],
            },
          );
        }
        if (options.path == '/users/me') {
          return ResponseBody.fromString(
            '{"type":"about:blank","title":"Forbidden","status":403,"detail":"Account not active yet.","code":"FORBIDDEN"}',
            403,
            headers: <String, List<String>>{
              Headers.contentTypeHeader: <String>['application/problem+json'],
            },
          );
        }
        return ResponseBody.fromString('{}', 404);
      });

      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(DioAuthRepository(dio)),
          tokenStorageProvider.overrideWithValue(InMemoryTokenStorage()),
        ],
      );
      addTearDown(container.dispose);

      final loginSub = container.listen(loginControllerProvider, (_, _) {});
      addTearDown(loginSub.close);
      final ctrl = container.read(loginControllerProvider.notifier);
      ctrl.updateMobileDigits('9876543210');
      await ctrl.requestOtp();
      ctrl.updateOtpDigits('123456');
      await ctrl.verifyAndSignIn();

      final session = container.read(sessionControllerProvider);
      expect(session, isA<AuthenticatedSession>());
      final auth = session as AuthenticatedSession;
      expect(auth.accessToken, 'limited-jwt');
      expect(auth.user.accountStatus, AccountStatus.pendingApproval);
    });

    test('DioAuthRepository parses 200 REJECTED /users/me with rejectionReason',
        () async {
      final dio = Dio(BaseOptions(baseUrl: 'http://10.0.2.2:8080/api/v1'));
      dio.httpClientAdapter = _FakeAdapter((options) async {
        return ResponseBody.fromString(
          '{"success":true,"message":"OK","data":{"id":"u-rej","uniqueId":"GGD-00099","fullName":"Rejected Applicant","email":"r@example.com","role":"DEVOTEE","accountStatus":"REJECTED","residenceStatus":"ACTIVE_RESIDENT","rejectionReason":"Select the correct centre.","centre":{"id":"c-ggd","name":"GGD VOICE"},"group":{"id":"g-nakula","name":"Nakula"},"counsellor":{"id":"p-1","name":"HG Pr","centreId":"c-ggd","centreName":"GGD VOICE"}},"meta":null}',
          200,
          headers: <String, List<String>>{
            Headers.contentTypeHeader: <String>['application/json'],
          },
        );
      });

      final repo = DioAuthRepository(dio);
      final res = await repo.fetchCurrentUser(
        accessToken: 'limited-jwt',
        mobileNumber: '+919876543210',
      );
      final user = (res as AuthSuccess<SessionUser>).value;
      expect(user.accountStatus, AccountStatus.rejected);
      expect(user.rejectionReason, 'Select the correct centre.');
    });

    test(
        'RegistrationController pre-fills resubmit form from GET /users/me when REJECTED',
        () async {
      final fakeUserRepo = _StubUserRepository(
        UserSuccess<ApiUserProfile>(
          ApiUserProfile(
            id: 'u-rej',
            uniqueId: 'GGD-00099',
            fullName: 'Server Prefilled Name',
            email: 'prefill@example.com',
            mobileNumber: '+919876543210',
            role: 'DEVOTEE',
            centre: const CentreSummary(id: 'c-nyc', name: 'Narhe Youth Center'),
            group: const GroupSummary(id: 'grp-bhima', name: 'Bhima'),
            counsellor: const CounsellorSummary(
              id: 'p-2',
              name: 'Sanket Pr',
              centreId: 'c-nyc',
              centreName: 'Narhe Youth Center',
            ),
            residenceStatus: 'NON_RESIDENT',
            accountStatus: 'REJECTED',
            profilePhotoUrl: 'https://cdn.example/photo.jpg',
            createdAt: DateTime.utc(2026, 12, 20),
          ),
        ),
      );

      final container = ProviderContainer(
        overrides: [
          userRepositoryProvider.overrideWithValue(fakeUserRepo),
          registrationRepositoryProvider.overrideWithValue(
            MockRegistrationRepository(simulatedDelay: Duration.zero),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.read(sessionControllerProvider.notifier).useMockRejected();

      final provider = registrationControllerProvider(true);
      container.listen(provider, (_, _) {});
      await Future<void>.delayed(Duration.zero);

      final state = container.read(provider);
      expect(state.hasPrefilledFromProfile, isTrue);
      expect(state.fullName, 'Server Prefilled Name');
      expect(state.email, 'prefill@example.com');
      expect(state.centreId, 'c-nyc');
      expect(state.groupId, 'grp-bhima');
      expect(state.counsellorId, 'p-2');
      expect(state.residenceStatus, ResidenceStatus.nonResident);
      expect(state.profilePhotoUrl, 'https://cdn.example/photo.jpg');
    });

    test(
        'RegistrationController falls back to local draft when GET /users/me returns 403',
        () async {
      final fakeUserRepo = _StubUserRepository(
        const UserError<ApiUserProfile>(
          ForbiddenFailure(message: 'Forbidden'),
        ),
      );

      final container = ProviderContainer(
        overrides: [
          userRepositoryProvider.overrideWithValue(fakeUserRepo),
          registrationRepositoryProvider.overrideWithValue(
            MockRegistrationRepository(simulatedDelay: Duration.zero),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.read(sessionControllerProvider.notifier).useMockRejected();

      final provider = registrationControllerProvider(true);
      container.listen(provider, (_, _) {});
      await Future<void>.delayed(Duration.zero);

      final state = container.read(provider);
      expect(state.hasPrefilledFromProfile, isFalse);
      expect(state.fullName, 'Mock Rejected Applicant');
    });

    test(
        'real (Dio) post-registration routes through LOGIN OTP flow to /account-status',
        () async {
      final otpPurposes = <String>[];
      final dio = Dio(BaseOptions(baseUrl: 'http://10.0.2.2:8080/api/v1'));
      dio.httpClientAdapter = _FakeAdapter((options) async {
        if (options.path == '/auth/otp/request') {
          final body = options.data as Map<String, dynamic>;
          otpPurposes.add('REQ:${body['purpose']}');
          final expires =
              DateTime.now().toUtc().add(const Duration(minutes: 5)).toIso8601String();
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":{"expiresAt":"$expires","resendAfterSeconds":45},"meta":null}',
            200,
            headers: <String, List<String>>{
              Headers.contentTypeHeader: <String>['application/json'],
            },
          );
        }
        if (options.path == '/auth/otp/verify') {
          final body = options.data as Map<String, dynamic>;
          otpPurposes.add('VER:${body['purpose']}');
          final expires =
              DateTime.now().toUtc().add(const Duration(minutes: 5)).toIso8601String();
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":{"verificationToken":"vt-${body['purpose']}","expiresAt":"$expires"},"meta":null}',
            200,
            headers: <String, List<String>>{
              Headers.contentTypeHeader: <String>['application/json'],
            },
          );
        }
        if (options.path == '/auth/login') {
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":{"accessToken":"limited-tok","refreshToken":"limited-ref","tokenType":"Bearer","expiresAt":"2026-12-25T15:00:00Z"},"meta":null}',
            200,
            headers: <String, List<String>>{
              Headers.contentTypeHeader: <String>['application/json'],
            },
          );
        }
        if (options.path == '/users/me') {
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":{"id":"reg-new","uniqueId":"","fullName":"New Devotee","role":"DEVOTEE","accountStatus":"PENDING_APPROVAL","residenceStatus":"ACTIVE_RESIDENT","centre":{"id":"c-ggd","name":"GGD VOICE"},"group":{"id":"g-nak","name":"Nakula"}},"meta":null}',
            200,
            headers: <String, List<String>>{
              Headers.contentTypeHeader: <String>['application/json'],
            },
          );
        }
        if (options.path == '/registrations/options') {
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":{"centres":[{"id":"c-ggd","name":"GGD VOICE"}],"groups":[{"id":"g-nak","name":"Nakula"}],"counsellors":[{"id":"p-1","name":"HG Pr","centreId":"c-ggd","centreName":"GGD VOICE"}],"residenceStatuses":["ACTIVE_RESIDENT"]},"meta":null}',
            200,
            headers: <String, List<String>>{
              Headers.contentTypeHeader: <String>['application/json'],
            },
          );
        }
        if (options.path == '/registrations/devotees') {
          return ResponseBody.fromString(
            '{"success":true,"message":"Created","data":{"id":"reg-new","status":"PENDING","submittedAt":"2026-12-25T10:00:00Z"},"meta":null}',
            201,
            headers: <String, List<String>>{
              Headers.contentTypeHeader: <String>['application/json'],
            },
          );
        }
        if (options.path == '/registrations/me/status') {
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":{"id":"reg-new","status":"PENDING","submittedAt":"2026-12-25T10:00:00Z"},"meta":null}',
            200,
            headers: <String, List<String>>{
              Headers.contentTypeHeader: <String>['application/json'],
            },
          );
        }
        return ResponseBody.fromString('{}', 404);
      });

      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(DioAuthRepository(dio)),
          registrationRepositoryProvider
              .overrideWithValue(DioRegistrationRepository(dio)),
          useMockRegistrationSessionProvider.overrideWithValue(false),
          tokenStorageProvider.overrideWithValue(InMemoryTokenStorage()),
        ],
      );
      addTearDown(container.dispose);

      // Verify RegistrationController submit returns needsOtpLogin=true without creating a session.
      final regProvider = registrationControllerProvider(false);
      final regCtrl = container.read(regProvider.notifier);
      final regSub = container.listen(regProvider, (_, _) {});
      addTearDown(regSub.close);

      regCtrl.updateMobileDigits('9876543210');
      await regCtrl.requestRegistrationOtp();
      regCtrl.updateOtpDigits('123456');
      await regCtrl.verifyRegistrationOtp();
      regCtrl.updateFullName('New Devotee');
      regCtrl.updateCentreId('c-ggd');
      regCtrl.updateGroupId('g-nak');
      regCtrl.updateCounsellorId('p-1');

      final submitted = await regCtrl.submit();
      expect(submitted, isTrue);
      expect(container.read(regProvider).needsOtpLogin, isTrue);
      expect(
        container.read(sessionControllerProvider),
        isA<UnauthenticatedSession>(),
      );

      // Follow the post-registration OTP login flow (purpose: LOGIN).
      final loginSub = container.listen(loginControllerProvider, (_, _) {});
      addTearDown(loginSub.close);
      final loginCtrl = container.read(loginControllerProvider.notifier);
      await loginCtrl.startPostRegistrationOtpLogin('9876543210');
      loginCtrl.updateOtpDigits('654321');
      await loginCtrl.verifyAndSignIn();

      expect(
        otpPurposes,
        <String>[
          'REQ:REGISTRATION',
          'VER:REGISTRATION',
          'REQ:LOGIN',
          'VER:LOGIN',
        ],
      );
      final session = container.read(sessionControllerProvider);
      expect(session, isA<AuthenticatedSession>());
      expect(
        (session as AuthenticatedSession).accessToken,
        'limited-tok',
      );
      expect(
        computeAppRedirect(session: session, location: AppRoutes.sadhanaPath),
        AppRoutes.accountStatusPath,
      );
    });
  });
}

class _StubUserRepository implements UserRepository {
  _StubUserRepository(this._meResult);

  final UserResult<ApiUserProfile> _meResult;

  @override
  Future<UserResult<ApiUserProfile>> fetchMe() async => _meResult;

  @override
  Future<UserResult<ApiUserProfile>> updateMe({
    String? fullName,
    String? email,
    String? profilePhotoUrl,
  }) =>
      throw UnimplementedError();

  @override
  Future<UserResult<NotificationSettingsPayload>> updateNotificationSettings(
    NotificationSettingsPayload settings,
  ) =>
      throw UnimplementedError();

  @override
  Future<UserResult<String>> uploadProfilePhoto({
    required Uint8List bytes,
    required String filename,
    required String contentType,
  }) =>
      throw UnimplementedError();

  @override
  Future<UserResult<ApiUserProfile>> toggleOnBreak({required bool onBreak}) =>
      throw UnimplementedError();

  @override
  Future<UserResult<ResidenceStatusChangeItem>> createResidenceStatusRequest({
    required ResidenceStatus requestedStatus,
    String? reason,
  }) =>
      throw UnimplementedError();

  @override
  Future<UserResult<List<ResidenceStatusChangeItem>>>
      fetchMyResidenceStatusRequests() => throw UnimplementedError();

  @override
  Future<UserResult<void>> withdrawResidenceStatusRequest(String requestId) =>
      throw UnimplementedError();
}
