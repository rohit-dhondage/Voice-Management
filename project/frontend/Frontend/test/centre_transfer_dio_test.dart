import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sadhna_tracker/features/centre_transfer/data/centre_transfer_dtos.dart';
import 'package:sadhna_tracker/features/centre_transfer/data/centre_transfer_repository.dart';
import 'package:sadhna_tracker/features/centre_transfer/domain/centre_transfer_models.dart';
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
  test('DioCentreTransferRepository hits all 5 Centre Transfer endpoints', () async {
    final calls = <String>[];
    Map<String, dynamic>? lastDecision;
    const headers = <String, List<String>>{
      Headers.contentTypeHeader: <String>['application/json'],
    };
    const transferJson =
        '{"id":"t1","userId":"u1","sourceCentreId":"c-ggd","destinationCentreId":"c-nyc","status":"PENDING_CURRENT_COUNSELLOR","reason":"Moving","createdAt":"2026-12-25T10:00:00Z"}';
    const historyJson =
        '{"id":"h1","action":"JOINED_CENTRE","actorId":"sys","actorName":"GGD VOICE","newValue":"GGD-00012","timestamp":"2026-06-01T00:00:00Z"}';

    final dio = Dio(BaseOptions(baseUrl: 'http://10.0.2.2:8080/api/v1'));
    dio.httpClientAdapter = _FakeAdapter((options) async {
      calls.add('${options.method} ${options.path}');
      switch ('${options.method} ${options.path}') {
        case 'POST /centre-transfer-requests':
          return ResponseBody.fromString(
            '{"success":true,"message":"Created","data":$transferJson,"meta":null}',
            201,
            headers: headers,
          );
        case 'GET /centre-transfer-requests/me':
        case 'GET /centre-transfer-requests/pending':
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":[$transferJson],"meta":null}',
            200,
            headers: headers,
          );
        case 'POST /centre-transfer-requests/t1/decision':
          lastDecision = options.data as Map<String, dynamic>;
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":${transferJson.replaceAll('PENDING_CURRENT_COUNSELLOR', 'REJECTED')},"meta":null}',
            200,
            headers: headers,
          );
        case 'GET /users/me/centre-history':
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":[$historyJson],"meta":null}',
            200,
            headers: headers,
          );
        default:
          throw StateError('Unexpected: ${options.method} ${options.path}');
      }
    });

    final repo = DioCentreTransferRepository(dio);
    expect(
      await repo.createTransferRequest(
        const CentreTransferCreateDto(
          destinationCentreId: 'c-nyc',
          reason: 'Moving',
        ),
      ),
      isA<CentreTransferSuccess<CentreTransferRequest>>(),
    );
    expect(
      await repo.fetchMyTransferRequests(),
      isA<CentreTransferSuccess<List<CentreTransferRequest>>>(),
    );
    expect(
      await repo.fetchPendingTransferRequests(),
      isA<CentreTransferSuccess<List<CentreTransferRequest>>>(),
    );
    expect(
      await repo.decideTransferRequest(
        't1',
        const DecisionRequestDto(
          decision: DecisionAction.reject,
          reason: 'Finish current commitments first',
        ),
      ),
      isA<CentreTransferSuccess<CentreTransferRequest>>(),
    );
    expect(lastDecision?['reason'], 'Finish current commitments first');
    expect(
      await repo.fetchMyCentreHistory(),
      isA<CentreTransferSuccess<List<AuditHistoryItem>>>(),
    );

    expect(calls, <String>[
      'POST /centre-transfer-requests',
      'GET /centre-transfer-requests/me',
      'GET /centre-transfer-requests/pending',
      'POST /centre-transfer-requests/t1/decision',
      'GET /users/me/centre-history',
    ]);
  });
}
