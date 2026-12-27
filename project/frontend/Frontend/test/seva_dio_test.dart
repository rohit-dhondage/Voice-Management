import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sadhna_tracker/features/seva/data/dio_seva_repository.dart';
import 'package:sadhna_tracker/features/seva/data/seva_dtos.dart';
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
  group('DioSevaRepository v0.4.0 (all finalized endpoints enabled)', () {
    test('calls core and un-gated Seva v2 endpoints over HTTP', () async {
      final capturedPaths = <String>[];
      final dio = Dio(BaseOptions(baseUrl: 'http://10.0.2.2:8080/api/v1'));
      dio.httpClientAdapter = _FakeAdapter((options) async {
        capturedPaths.add(options.path);
        const headers = <String, List<String>>{
          Headers.contentTypeHeader: <String>['application/json'],
        };
        if (options.path == '/seva/catalogue') {
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":[{"id":"s1","name":"Morning Offering","capacityPerDay":1,"frequencyLimit":{"scope":"CENTRE","maxDaysPerWeek":2},"offeringWindow":{"type":"MORNING_OFFERING","startTimeIst":"05:00","endTimeIst":"10:00"},"groupEligibility":["ARJUNA"],"isCustom":false,"active":true}],"meta":{"page":0,"size":50,"totalElements":1,"totalPages":1}}',
            200,
            headers: headers,
          );
        }
        if (options.path == '/seva/roster/weekly') {
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":{"weekStartDate":"2026-12-21","weekEndDate":"2026-12-27","cells":[{"sevaId":"s1","sevaName":"Morning Offering","date":"2026-12-21","capacity":2,"vacantCount":1,"assignments":[{"id":"a1","devoteeId":"u1","devoteeName":"Ravi Pr","sevaId":"s1","sevaName":"Morning Offering","assignmentDate":"2026-12-21","status":"RELEASED"}]}]},"meta":null}',
            200,
            headers: headers,
          );
        }
        if (options.path == '/seva/assignments/me') {
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":[{"id":"a1","devoteeId":"u1","devoteeName":"Ravi Pr","sevaId":"s1","sevaName":"Morning Offering","assignmentDate":"2026-12-21","status":"LATE_VERIFIED"}],"meta":{"page":0,"size":50,"totalElements":1,"totalPages":1}}',
            200,
            headers: headers,
          );
        }
        if (options.path == '/seva/assignments/a1/completion') {
          return ResponseBody.fromString(
            '{"success":true,"message":"Created","data":{"id":"c1","assignmentId":"a1","completed":true,"reportedAt":"2026-12-21T03:00:00Z","verificationStatus":"AWAITING_VERIFICATION","remarks":"Done"},"meta":null}',
            201,
            headers: headers,
          );
        }
        if (options.path == '/seva/weeks/2026-12-21/status') {
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":{"weekStartDate":"2026-12-21","weekEndDate":"2026-12-27","status":"ONGOING","opensAtUtc":"2026-12-18T18:30:00Z","locksAtUtc":"2026-12-27T18:30:00Z"},"meta":null}',
            200,
            headers: headers,
          );
        }
        if (options.path == '/seva/availability') {
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":[{"sevaId":"s1","sevaName":"Morning Offering","date":"2026-12-21","capacity":1,"assignedDevoteeNames":[],"vacantCount":1,"heldByMe":false,"bookable":true}],"meta":null}',
            200,
            headers: headers,
          );
        }
        if (options.path == '/seva/me/weekly-progress') {
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":{"weekStartDate":"2026-12-21","requiredCount":4,"bookedCount":2,"awaitingVerificationCount":1,"verifiedCount":1,"remainingCount":2,"minimumPaused":false},"meta":null}',
            200,
            headers: headers,
          );
        }
        if (options.path == '/seva/bookings') {
          return ResponseBody.fromString(
            '{"success":true,"message":"Created","data":{"id":"a2","devoteeId":"u1","devoteeName":"Dev","sevaId":"s1","sevaName":"Morning Offering","assignmentDate":"2026-12-21","status":"ASSIGNED"},"meta":null}',
            201,
            headers: headers,
          );
        }
        if (options.path == '/seva/assignments/a1/replacement-candidates') {
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":[{"id":"u2","uniqueId":"GGD-00002","fullName":"Ravi Pr","groupName":"Arjuna"}],"meta":null}',
            200,
            headers: headers,
          );
        }
        if (options.path == '/seva/assignments/a1/replacement-requests') {
          return ResponseBody.fromString(
            '{"success":true,"message":"Created","data":[{"id":"r1","assignmentId":"a1","sevaName":"Morning Offering","assignmentDate":"2026-12-21","senderId":"u1","senderName":"Me","recipientId":"u2","recipientName":"Ravi Pr","status":"PENDING","createdAt":"2026-12-21T03:00:00Z"}],"meta":null}',
            201,
            headers: headers,
          );
        }
        if (options.path == '/seva/replacement-requests/incoming' ||
            options.path == '/seva/replacement-requests/outgoing') {
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":[],"meta":{"page":0,"size":50,"totalElements":0,"totalPages":0}}',
            200,
            headers: headers,
          );
        }
        if (options.path == '/seva/replacement-requests/r1/decision' ||
            options.path == '/seva/replacement-requests/r1/cancel') {
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":{"id":"r1","assignmentId":"a1","sevaName":"Morning Offering","assignmentDate":"2026-12-21","senderId":"u1","senderName":"Me","recipientId":"u2","recipientName":"Ravi Pr","status":"ACCEPTED","createdAt":"2026-12-21T03:00:00Z"},"meta":null}',
            200,
            headers: headers,
          );
        }
        return ResponseBody.fromString('{}', 404);
      });

      final repo = DioSevaRepository(dio);

      final cat =
          (await repo.fetchCatalogue() as SevaSuccess<List<SevaCatalogueItem>>)
              .value;
      expect(cat.single.capacityPerDay, 1);

      final roster = (await repo.fetchWeeklyRoster(DateTime(2026, 12, 23))
              as SevaSuccess<WeeklySevaRosterData>)
          .value;
      expect(roster.cells.single.vacantCount, 1);
      expect(
        roster.cells.single.assignments.single.status,
        SevaAssignmentDataStatus.released,
      );

      final mine = (await repo.fetchMyAssignments()
              as SevaSuccess<List<SevaAssignmentData>>)
          .value;
      expect(mine.single.status, SevaAssignmentDataStatus.lateVerified);

      final cmp = (await repo.reportCompletion(
        'a1',
        const SevaCompletionReportRequestDto(completed: true, remarks: 'Done'),
      ) as SevaSuccess<SevaCompletion>)
          .value;
      expect(cmp.verificationStatus, SevaVerificationStatus.awaitingVerification);

      // Un-gated Seva v2 endpoints now hit HTTP directly.
      expect(
        (await repo.fetchWeekStatus(DateTime(2026, 12, 21))
                as SevaSuccess<SevaWeekStatusData?>)
            .value
            ?.status,
        SevaWeekStatus.ongoing,
      );
      expect(
        (await repo.fetchAvailability(DateTime(2026, 12, 21))
                as SevaSuccess<List<SevaAvailabilityItem>>)
            .value
            .single
            .bookable,
        isTrue,
      );
      expect(
        (await repo.fetchWeeklyProgress(DateTime(2026, 12, 21))
                as SevaSuccess<SevaWeeklyProgressData?>)
            .value
            ?.requiredCount,
        4,
      );
      expect(
        (await repo.bookSeva(
          SevaBookingCreateRequestDto(sevaId: 's1', date: DateTime(2026, 12, 21)),
        ) as SevaSuccess<SevaAssignmentData>)
            .value
            .id,
        'a2',
      );
      expect(
        (await repo.fetchReplacementCandidates('a1')
                as SevaSuccess<List<SevaReplacementCandidate>>)
            .value
            .single
            .id,
        'u2',
      );
      expect(
        (await repo.sendReplacementRequests(
          'a1',
          const SevaReplacementRequestCreateDto(recipientIds: <String>['u2']),
        ) as SevaSuccess<List<SevaReplacementRequestData>>)
            .value
            .single
            .id,
        'r1',
      );
      await repo.fetchIncomingReplacements();
      await repo.fetchOutgoingReplacements();
      await repo.decideReplacement(
        'r1',
        const DecisionRequestDto(decision: DecisionAction.approve),
      );
      await repo.cancelReplacement('r1');

      expect(
        capturedPaths,
        containsAll(<String>[
          '/seva/weeks/2026-12-21/status',
          '/seva/availability',
          '/seva/me/weekly-progress',
          '/seva/bookings',
          '/seva/assignments/a1/replacement-candidates',
          '/seva/assignments/a1/replacement-requests',
          '/seva/replacement-requests/incoming',
          '/seva/replacement-requests/outgoing',
          '/seva/replacement-requests/r1/decision',
          '/seva/replacement-requests/r1/cancel',
        ]),
      );
    });
  });
}
