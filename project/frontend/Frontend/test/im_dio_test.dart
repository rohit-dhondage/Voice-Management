import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sadhna_tracker/core/config/feature_flags.dart';
import 'package:sadhna_tracker/core/network/app_failure.dart';
import 'package:sadhna_tracker/features/im/data/dio_im_repository.dart';
import 'package:sadhna_tracker/features/im/data/im_dtos.dart';
import 'package:sadhna_tracker/features/im/domain/im_models.dart';
import 'package:sadhna_tracker/features/seva/domain/seva_models.dart';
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
  group('DioImRepository v0.4.0 (all finalized endpoints enabled)', () {
    test('all finalized FeatureFlags default to true without ENABLE_PROPOSED',
        () {
      expect(FeatureFlags.proposedOverrideActive, isFalse);
      expect(FeatureFlags.sadhanaStats, isTrue);
      expect(FeatureFlags.sadhanaAuditHistory, isTrue);
      expect(FeatureFlags.sevaWeekStatus, isTrue);
      expect(FeatureFlags.sevaAvailability, isTrue);
      expect(FeatureFlags.sevaDirectBooking, isTrue);
      expect(FeatureFlags.sevaWeeklyProgress, isTrue);
      expect(FeatureFlags.sevaPeerReplacement, isTrue);
      expect(FeatureFlags.userOnBreak, isTrue);
      expect(FeatureFlags.residenceStatusRequests, isTrue);
      expect(FeatureFlags.counsellorChangePendingAndWithdraw, isTrue);
      expect(FeatureFlags.preacherOnboarding, isTrue);
      expect(FeatureFlags.registrationHistory, isTrue);
      expect(FeatureFlags.preacherDevoteeDrillDown, isTrue);
      expect(FeatureFlags.preacherGroupPromotion, isTrue);
      expect(FeatureFlags.preacherResidenceStatusQueue, isTrue);
      expect(FeatureFlags.imDayTable, isTrue);
      expect(FeatureFlags.imDevoteeLookup, isTrue);
      expect(FeatureFlags.imCustomSeva, isTrue);
      expect(FeatureFlags.imAppointments, isTrue);
      expect(FeatureFlags.centreTransfer, isTrue);
    });

    test('calls all core and un-gated /im/* endpoints over HTTP', () async {
      final capturedPaths = <String>[];
      Map<String, dynamic>? lastAssignmentBody;
      final dio = Dio(BaseOptions(baseUrl: 'http://10.0.2.2:8080/api/v1'));
      dio.httpClientAdapter = _FakeAdapter((options) async {
        capturedPaths.add(options.path);
        const headers = <String, List<String>>{
          Headers.contentTypeHeader: <String>['application/json'],
        };
        if (options.path == '/im/dashboard') {
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":{"centreId":"c-ggd","totalBookingsCount":24,"pendingReplacementsCount":2,"pendingCompletionsCount":5,"activeShortagesCount":3},"meta":null}',
            200,
            headers: headers,
          );
        }
        if (options.path == '/im/seva/catalogue/s1') {
          return ResponseBody.fromString(
            '{"type":"about:blank","title":"Conflict","status":409,"detail":"Capacity below booked.","code":"CAPACITY_BELOW_BOOKED"}',
            409,
            headers: const <String, List<String>>{
              Headers.contentTypeHeader: <String>['application/problem+json'],
            },
          );
        }
        if (options.path == '/im/seva/assignments') {
          lastAssignmentBody = options.data as Map<String, dynamic>;
          return ResponseBody.fromString(
            '{"success":true,"message":"Created","data":{"id":"a1","devoteeId":"u1","devoteeName":"Dhruv","sevaId":"s1","sevaName":"Corridor Area","assignmentDate":"2026-12-26","status":"ASSIGNED"},"meta":null}',
            201,
            headers: headers,
          );
        }
        if (options.path == '/im/seva/assignments/a1') {
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":{"id":"a1","devoteeId":"u1","devoteeName":"Dhruv","sevaId":"s1","sevaName":"Corridor Area","assignmentDate":"2026-12-26","status":"RELEASED"},"meta":null}',
            200,
            headers: headers,
          );
        }
        if (options.path == '/im/seva/completions/c1/decision') {
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":{"id":"c1","assignmentId":"a1","completed":true,"reportedAt":"2026-12-25T10:00:00Z","verificationStatus":"REJECTED","rejectionReason":"Incomplete"},"meta":null}',
            200,
            headers: headers,
          );
        }
        if (options.path == '/im/seva/shortages') {
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":[{"sevaId":"s1","sevaName":"Corridor Area","date":"2026-12-26","requiredCount":2,"assignedCount":1,"shortageCount":1}],"meta":{"page":0,"size":50,"totalElements":1,"totalPages":1}}',
            200,
            headers: headers,
          );
        }
        if (options.path == '/im/appointments/resign' ||
            options.path == '/im/appointments/current' ||
            options.path == '/im/appointments' ||
            options.path == '/im/appointments/ap1/terminate') {
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":{"id":"ap1","centreId":"c-ggd","devoteeId":"u-im","devoteeName":"Mock IM","status":"ENDED","startedAt":"2026-10-01T06:00:00Z","endedAt":"2026-12-25T11:00:00Z"},"meta":null}',
            200,
            headers: headers,
          );
        }
        if (options.path == '/im/seva/day') {
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":[],"meta":null}',
            200,
            headers: headers,
          );
        }
        if (options.path == '/im/devotees') {
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":[],"meta":{"page":0,"size":50,"totalElements":0,"totalPages":0}}',
            200,
            headers: headers,
          );
        }
        if (options.path == '/im/devotees/u1/break/end') {
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":{},"meta":null}',
            200,
            headers: headers,
          );
        }
        if (options.path == '/im/seva/custom' ||
            options.path == '/im/seva/custom/cs1') {
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":{"id":"cs1","name":"Special","capacityPerDay":2,"isCustom":true,"active":true},"meta":null}',
            200,
            headers: headers,
          );
        }
        if (options.path == '/im/appointments/history') {
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":[],"meta":{"page":0,"size":50,"totalElements":0,"totalPages":0}}',
            200,
            headers: headers,
          );
        }
        return ResponseBody.fromString('{}', 404);
      });

      final repo = DioImRepository(dio);

      final dash =
          (await repo.fetchDashboard() as ImSuccess<ImDashboardData>).value;
      expect(dash.totalBookingsCount, 24);
      expect(dash.pendingReplacementsCount, 2);

      final capErr = await repo.updateSevaCapacity(
        's1',
        const ImSevaCapacityUpdateRequestDto(capacityPerDay: 1),
      );
      expect((capErr as ImError<SevaCatalogueItem>).failure, isA<ConflictFailure>());

      final created = (await repo.createAssignment(
        SevaAssignmentCreateRequestDto(
          devoteeId: 'u1',
          sevaId: 's1',
          assignmentDate: DateTime(2026, 12, 26),
          overrideFrequencyLimit: true,
          overrideReason: 'Festival day coverage',
        ),
      ) as ImSuccess<SevaAssignmentData>)
          .value;
      expect(created.status, SevaAssignmentDataStatus.assigned);
      expect(lastAssignmentBody?['overrideFrequencyLimit'], isTrue);
      expect(lastAssignmentBody?['overrideReason'], 'Festival day coverage');

      final released = (await repo.updateAssignment(
        'a1',
        const SevaAssignmentUpdateRequestDto(status: 'RELEASED'),
      ) as ImSuccess<SevaAssignmentData>)
          .value;
      expect(released.status, SevaAssignmentDataStatus.released);

      final decided = (await repo.decideCompletion(
        'c1',
        const DecisionRequestDto(
          decision: DecisionAction.reject,
          reason: 'Incomplete',
        ),
      ) as ImSuccess<SevaCompletion>)
          .value;
      expect(decided.verificationStatus, SevaVerificationStatus.rejected);

      final shortages =
          (await repo.fetchShortages() as ImSuccess<List<SevaShortageItem>>)
              .value;
      expect(shortages.single.shortageCount, 1);

      final resigned =
          (await repo.resignAppointment() as ImSuccess<ImAppointmentData>).value;
      expect(resigned.status, ImAppointmentStatus.ended);

      // Verify all un-gated IM v0.4.0 endpoints make HTTP calls directly.
      await repo.fetchDayTable(DateTime(2026, 12, 26));
      await repo.fetchDevotees();
      await repo.endDevoteeBreak('u1');
      await repo.createCustomSeva(
        CustomSevaCreateRequestDto(
          name: 'Special',
          dates: <DateTime>[DateTime(2026, 12, 26)],
          capacity: 2,
        ),
      );
      await repo.updateCustomSeva(
        'cs1',
        const CustomSevaUpdateRequestDto(active: false),
      );
      await repo.fetchCurrentAppointment();
      await repo.fetchAppointmentHistory();
      await repo.appointIm(
        const ImAppointmentCreateRequestDto(centreId: 'c-ggd', devoteeId: 'u1'),
      );
      await repo.terminateAppointment('ap1');

      expect(
        capturedPaths,
        containsAll(<String>[
          '/im/seva/day',
          '/im/devotees',
          '/im/devotees/u1/break/end',
          '/im/seva/custom',
          '/im/seva/custom/cs1',
          '/im/appointments/current',
          '/im/appointments/history',
          '/im/appointments',
          '/im/appointments/ap1/terminate',
        ]),
      );
    });
  });
}
