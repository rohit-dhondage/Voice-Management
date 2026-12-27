import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sadhna_tracker/core/session/session_models.dart';
import 'package:sadhna_tracker/features/preacher/data/dio_preacher_repository.dart';
import 'package:sadhna_tracker/features/preacher/data/preacher_dtos.dart';
import 'package:sadhna_tracker/features/preacher/domain/preacher_models.dart';
import 'package:sadhna_tracker/features/sadhana/domain/sadhana_models.dart';
import 'package:sadhna_tracker/features/seva/domain/seva_models.dart';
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
  group('DioPreacherRepository v0.4.0', () {
    test('calls dashboard, filtered lists, devotees, suspend, reactivate, residence-status, and decisions', () async {
      final calls = <String>[];
      final capturedQueries = <String, Map<String, dynamic>>{};
      Map<String, dynamic>? lastSuspendBody;
      Map<String, dynamic>? lastResidenceBody;
      Map<String, dynamic>? lastDecisionBody;

      const jsonHeaders = <String, List<String>>{
        Headers.contentTypeHeader: <String>['application/json'],
      };
      const userJson =
          '{"id":"u1","uniqueId":"GGD-00012","fullName":"Arjuna Das","mobileNumber":"+919876543210","role":"DEVOTEE","isIm":false,"onBreak":false,"dailySadhanaReminderEnabled":true,"residenceStatus":"NON_RESIDENT","accountStatus":"SUSPENDED","createdAt":"2026-06-01T00:00:00Z"}';

      final dio = Dio(BaseOptions(baseUrl: 'http://10.0.2.2:8080/api/v1'));
      dio.httpClientAdapter = _FakeAdapter((options) async {
        calls.add('${options.method} ${options.path}');
        if (options.queryParameters.isNotEmpty) {
          capturedQueries['${options.method} ${options.path}'] =
              Map<String, dynamic>.from(options.queryParameters);
        }
        switch ('${options.method} ${options.path}') {
          case 'GET /preacher/dashboard':
            return ResponseBody.fromString(
              '{"success":true,"message":"OK","data":{"counseleeCount":3,"centreResidentCount":3,"pendingRegistrationsCount":2,"pendingRequestsCount":1},"meta":null}',
              200,
              headers: jsonHeaders,
            );
          case 'GET /preacher/counselees':
          case 'GET /preacher/centre-residents':
            return ResponseBody.fromString(
              '{"success":true,"message":"OK","data":[{"id":"u1","uniqueId":"GGD-00012","fullName":"Arjuna Das","centreName":"GGD VOICE","groupName":"Arjuna","residenceStatus":"ACTIVE_RESIDENT"}],"meta":{"page":0,"size":50,"totalElements":1,"totalPages":1}}',
              200,
              headers: jsonHeaders,
            );
          case 'GET /preacher/devotees':
            return ResponseBody.fromString(
              '{"success":true,"message":"OK","data":[{"id":"u1","uniqueId":"GGD-00012","fullName":"Arjuna Das","centreName":"GGD VOICE","groupName":"Arjuna","residenceStatus":"ACTIVE_RESIDENT","accountStatus":"ACTIVE","relationship":"BOTH"}],"meta":{"page":0,"size":50,"totalElements":1,"totalPages":1}}',
              200,
              headers: jsonHeaders,
            );
          case 'POST /preacher/devotees/u1/suspend':
            lastSuspendBody = options.data as Map<String, dynamic>;
            return ResponseBody.fromString(
              '{"success":true,"message":"Suspended","data":$userJson,"meta":null}',
              200,
              headers: jsonHeaders,
            );
          case 'POST /preacher/devotees/u1/reactivate':
            return ResponseBody.fromString(
              '{"success":true,"message":"Reactivated","data":${userJson.replaceAll('SUSPENDED', 'ACTIVE')},"meta":null}',
              200,
              headers: jsonHeaders,
            );
          case 'PUT /preacher/devotees/u1/residence-status':
            lastResidenceBody = options.data as Map<String, dynamic>;
            return ResponseBody.fromString(
              '{"success":true,"message":"Updated","data":$userJson,"meta":null}',
              200,
              headers: jsonHeaders,
            );
          case 'GET /preacher/registrations/pending':
          case 'GET /preacher/onboarding/pending':
            return ResponseBody.fromString(
              '{"success":true,"message":"OK","data":[{"id":"reg-1","fullName":"Rohan","email":"rohan@example.com","centreId":"c1","status":"PENDING","submittedAt":"2026-12-24T10:00:00Z"}],"meta":{"page":0,"size":50,"totalElements":1,"totalPages":1}}',
              200,
              headers: jsonHeaders,
            );
          case 'POST /preacher/registrations/reg-1/decision':
          case 'POST /preacher/onboarding/onb-1/decision':
            lastDecisionBody = options.data as Map<String, dynamic>;
            return ResponseBody.fromString(
              '{"success":true,"message":"OK","data":null,"meta":null}',
              200,
              headers: jsonHeaders,
            );
          case 'GET /preacher/requests/pending':
            return ResponseBody.fromString(
              '{"success":true,"message":"OK","data":[{"id":"prq-1","requestType":"COUNSELLOR_CHANGE","requesterId":"u1","requesterName":"Arjuna Das","status":"PENDING","createdAt":"2026-12-24T10:00:00Z"}],"meta":{"page":0,"size":50,"totalElements":1,"totalPages":1}}',
              200,
              headers: jsonHeaders,
            );
          case 'POST /preacher/requests/prq-1/decision':
            lastDecisionBody = options.data as Map<String, dynamic>;
            return ResponseBody.fromString(
              '{"success":true,"message":"OK","data":{"id":"prq-1","requestType":"COUNSELLOR_CHANGE","requesterId":"u1","requesterName":"Arjuna Das","status":"REJECTED","createdAt":"2026-12-24T10:00:00Z"},"meta":null}',
              200,
              headers: jsonHeaders,
            );
          case 'GET /preacher/devotees/u1/sadhana':
            return ResponseBody.fromString(
              '{"success":true,"message":"OK","data":[{"weekStartDate":"2026-12-14","weekEndDate":"2026-12-20","locked":true,"groupName":"Arjuna","finalWeeklyPercentage":84.5,"entries":[]}],"meta":{"page":0,"size":20,"totalElements":1,"totalPages":1}}',
              200,
              headers: jsonHeaders,
            );
          case 'GET /preacher/devotees/u1/seva':
            return ResponseBody.fromString(
              '{"success":true,"message":"OK","data":[{"id":"a1","devoteeId":"u1","devoteeName":"Arjuna Das","sevaId":"s1","sevaName":"Morning Offering","assignmentDate":"2026-12-21","status":"VERIFIED"}],"meta":{"page":0,"size":20,"totalElements":1,"totalPages":1}}',
              200,
              headers: jsonHeaders,
            );
          case 'POST /preacher/counselees/u1/promote':
            return ResponseBody.fromString(
              '{"success":true,"message":"Promoted","data":$userJson,"meta":null}',
              200,
              headers: jsonHeaders,
            );
          case 'GET /preacher/residence-status-requests/pending':
            return ResponseBody.fromString(
              '{"success":true,"message":"OK","data":[{"id":"rsr-1","userId":"u1","previousStatus":"NON_RESIDENT","requestedStatus":"ACTIVE_RESIDENT","status":"PENDING","createdAt":"2026-12-24T10:00:00Z"}],"meta":{"page":0,"size":50,"totalElements":1,"totalPages":1}}',
              200,
              headers: jsonHeaders,
            );
          case 'POST /preacher/residence-status-requests/rsr-1/decision':
            lastDecisionBody = options.data as Map<String, dynamic>;
            return ResponseBody.fromString(
              '{"success":true,"message":"OK","data":{"id":"rsr-1","userId":"u1","previousStatus":"NON_RESIDENT","requestedStatus":"ACTIVE_RESIDENT","status":"REJECTED","decisionReason":"Need confirmation","createdAt":"2026-12-24T10:00:00Z"},"meta":null}',
              200,
              headers: jsonHeaders,
            );
          default:
            throw StateError('Unexpected request: ${options.method} ${options.path}');
        }
      });

      final repo = DioPreacherRepository(dio);

      final dash = await repo.fetchDashboard();
      expect(dash, isA<PreacherSuccess<PreacherDashboardData>>());

      await repo.fetchCounselees(groupId: 'grp-arjuna', search: 'Arjuna');
      expect(capturedQueries['GET /preacher/counselees']?['groupId'], 'grp-arjuna');
      expect(capturedQueries['GET /preacher/counselees']?['search'], 'Arjuna');

      await repo.fetchCentreResidents(groupId: 'grp-bhima', search: 'Dhruv');
      expect(
        capturedQueries['GET /preacher/centre-residents']?['groupId'],
        'grp-bhima',
      );
      expect(capturedQueries['GET /preacher/centre-residents']?['search'], 'Dhruv');

      final devotees = await repo.fetchMonitoredDevotees(
        groupId: 'grp-arjuna',
        relationship: DevoteeRelationship.both,
        search: 'GGD-00012',
      );
      expect(devotees, isA<PreacherSuccess<List<MonitoredDevoteeItem>>>());
      final list = (devotees as PreacherSuccess<List<MonitoredDevoteeItem>>).value;
      expect(list.single.relationship, DevoteeRelationship.both);
      expect(list.single.isCounselee, isTrue);
      expect(list.single.isCentreResident, isTrue);
      expect(capturedQueries['GET /preacher/devotees']?['relationship'], 'BOTH');

      final suspended = await repo.suspendDevotee(
        'u1',
        const SuspendDevoteeRequestDto(reason: 'Repeated guideline violation'),
      );
      expect(suspended, isA<PreacherSuccess<ApiUserProfile>>());
      expect(lastSuspendBody?['reason'], 'Repeated guideline violation');

      final reactivated = await repo.reactivateDevotee('u1');
      expect(reactivated, isA<PreacherSuccess<ApiUserProfile>>());

      final updatedRes = await repo.updateResidenceStatus(
        'u1',
        const DirectResidenceStatusRequestDto(
          residenceStatus: ResidenceStatus.nonResident,
          reason: 'Moved out of hostel',
        ),
      );
      expect(updatedRes, isA<PreacherSuccess<ApiUserProfile>>());
      expect(lastResidenceBody?['residenceStatus'], 'NON_RESIDENT');
      expect(lastResidenceBody?['reason'], 'Moved out of hostel');

      await repo.fetchPendingRegistrations();
      await repo.decideRegistration(
        'reg-1',
        const DecisionRequestDto(
          decision: DecisionAction.reject,
          reason: 'Wrong centre selected',
        ),
      );
      expect(lastDecisionBody?['decision'], 'REJECT');
      expect(lastDecisionBody?['reason'], 'Wrong centre selected');

      await repo.fetchPendingRequests();
      await repo.decideRequest(
        'prq-1',
        const DecisionRequestDto(
          decision: DecisionAction.reject,
          reason: 'Discuss with current counsellor first',
        ),
      );
      expect(lastDecisionBody?['reason'], 'Discuss with current counsellor first');

      await repo.fetchPendingOnboarding();
      await repo.decideOnboarding(
        'onb-1',
        const DecisionRequestDto(decision: DecisionAction.approve),
      );

      final sadhanaHist = await repo.fetchDevoteeSadhanaHistory('u1');
      expect(sadhanaHist, isA<PreacherSuccess<List<SadhanaWeek>>>());

      final sevaHist = await repo.fetchDevoteeSevaHistory('u1');
      expect(sevaHist, isA<PreacherSuccess<List<SevaAssignmentData>>>());

      final promoted = await repo.promoteCounselee(
        'u1',
        const GroupPromotionRequestDto(
          targetGroupId: 'grp-bhima',
          reason: 'Consistent Sadhana',
        ),
      );
      expect(promoted, isA<PreacherSuccess<ApiUserProfile>>());

      final resQueue = await repo.fetchPendingResidenceStatusRequests();
      expect(
        resQueue,
        isA<PreacherSuccess<List<ResidenceStatusChangeItem>>>(),
      );

      final resDecided = await repo.decideResidenceStatusRequest(
        'rsr-1',
        const DecisionRequestDto(
          decision: DecisionAction.reject,
          reason: 'Need confirmation',
        ),
      );
      expect(resDecided, isA<PreacherSuccess<ResidenceStatusChangeItem>>());
      expect(lastDecisionBody?['reason'], 'Need confirmation');

      expect(calls, containsAll(<String>[
        'GET /preacher/dashboard',
        'GET /preacher/counselees',
        'GET /preacher/centre-residents',
        'GET /preacher/devotees',
        'POST /preacher/devotees/u1/suspend',
        'POST /preacher/devotees/u1/reactivate',
        'PUT /preacher/devotees/u1/residence-status',
        'GET /preacher/registrations/pending',
        'POST /preacher/registrations/reg-1/decision',
        'GET /preacher/requests/pending',
        'POST /preacher/requests/prq-1/decision',
        'GET /preacher/onboarding/pending',
        'POST /preacher/onboarding/onb-1/decision',
        'GET /preacher/devotees/u1/sadhana',
        'GET /preacher/devotees/u1/seva',
        'POST /preacher/counselees/u1/promote',
        'GET /preacher/residence-status-requests/pending',
        'POST /preacher/residence-status-requests/rsr-1/decision',
      ]));
    });
  });
}
