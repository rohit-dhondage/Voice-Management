import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sadhna_tracker/core/session/session_models.dart';
import 'package:sadhna_tracker/features/preacher/domain/preacher_models.dart';
import 'package:sadhna_tracker/features/profile/domain/profile_models.dart';
import 'package:sadhna_tracker/features/registration/data/dio_registration_repository.dart';
import 'package:sadhna_tracker/features/registration/domain/registration_models.dart';
import 'package:sadhna_tracker/features/seva/data/dio_seva_repository.dart';
import 'package:sadhna_tracker/features/seva/domain/seva_models.dart';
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
  test('Step 2b Dio endpoints: break, residence requests, reg history, seva history', () async {
    final calls = <String>[];
    const jsonHeaders = <String, List<String>>{
      Headers.contentTypeHeader: <String>['application/json'],
    };
    const userJson =
        '{"id":"u1","uniqueId":"GGD-00012","fullName":"Dev","mobileNumber":"+919876543210","role":"DEVOTEE","isIm":false,"onBreak":true,"dailySadhanaReminderEnabled":true,"residenceStatus":"ACTIVE_RESIDENT","accountStatus":"ACTIVE","createdAt":"2026-06-01T00:00:00Z"}';
    const rsrJson =
        '{"id":"r1","userId":"u1","previousStatus":"ACTIVE_RESIDENT","requestedStatus":"NON_RESIDENT","status":"PENDING","createdAt":"2026-12-25T10:00:00Z"}';
    const histJson =
        '{"id":"h1","action":"ASSIGNED","actorId":"sys","actorName":"System","newValue":"ASSIGNED","timestamp":"2026-12-25T10:00:00Z"}';

    final dio = Dio(BaseOptions(baseUrl: 'http://10.0.2.2:8080/api/v1'));
    dio.httpClientAdapter = _FakeAdapter((options) async {
      calls.add('${options.method} ${options.path}');
      switch ('${options.method} ${options.path}') {
        case 'PUT /users/me/break':
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":$userJson,"meta":null}',
            200,
            headers: jsonHeaders,
          );
        case 'POST /residence-status-requests':
          return ResponseBody.fromString(
            '{"success":true,"message":"Created","data":$rsrJson,"meta":null}',
            201,
            headers: jsonHeaders,
          );
        case 'GET /residence-status-requests/me':
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":[$rsrJson],"meta":null}',
            200,
            headers: jsonHeaders,
          );
        case 'DELETE /residence-status-requests/r1':
          return ResponseBody.fromString('', 204);
        case 'GET /registrations/reg-1/history':
        case 'GET /seva/assignments/a1/history':
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":[$histJson],"meta":null}',
            200,
            headers: jsonHeaders,
          );
        default:
          throw StateError('Unexpected: ${options.method} ${options.path}');
      }
    });

    final userRepo = DioUserRepository(dio);
    final br = await userRepo.toggleOnBreak(onBreak: true);
    expect(br, isA<UserSuccess<ApiUserProfile>>());
    expect((br as UserSuccess<ApiUserProfile>).value.onBreak, isTrue);

    final created = await userRepo.createResidenceStatusRequest(
      requestedStatus: ResidenceStatus.nonResident,
      reason: 'Moving home',
    );
    expect(created, isA<UserSuccess<ResidenceStatusChangeItem>>());

    final mine = await userRepo.fetchMyResidenceStatusRequests();
    expect(mine, isA<UserSuccess<List<ResidenceStatusChangeItem>>>());

    final withdrawn = await userRepo.withdrawResidenceStatusRequest('r1');
    expect(withdrawn, isA<UserSuccess<void>>());

    final regRepo = DioRegistrationRepository(dio);
    final regHist = await regRepo.fetchRegistrationHistory('reg-1');
    expect(regHist, isA<RegistrationSuccess<List<AuditHistoryItem>>>());

    final sevaRepo = DioSevaRepository(dio);
    final sevaHist = await sevaRepo.fetchAssignmentHistory('a1');
    expect(sevaHist, isA<SevaSuccess<List<AuditHistoryItem>>>());

    expect(calls, <String>[
      'PUT /users/me/break',
      'POST /residence-status-requests',
      'GET /residence-status-requests/me',
      'DELETE /residence-status-requests/r1',
      'GET /registrations/reg-1/history',
      'GET /seva/assignments/a1/history',
    ]);
  });
}
