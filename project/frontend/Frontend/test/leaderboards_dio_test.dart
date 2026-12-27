import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sadhna_tracker/core/network/app_failure.dart';
import 'package:sadhna_tracker/features/leaderboards/data/dio_leaderboard_repository.dart';
import 'package:sadhna_tracker/features/leaderboards/domain/leaderboard_models.dart';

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
  group('DioLeaderboardRepository v0.4.0', () {
    test('sends metricType, groupId, dates, full, pagination & parses 2-decimal ties',
        () async {
      final captured = <RequestOptions>[];
      final dio = Dio(BaseOptions(baseUrl: 'http://10.0.2.2:8080/api/v1'));
      dio.httpClientAdapter = _FakeAdapter((options) async {
        captured.add(options);
        if (options.path == '/leaderboards/me') {
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":{"weeklyGroupRank":{"rank":2,"userId":"u1","uniqueId":"GGD-00012","devoteeName":"Dev","groupId":"g1","groupName":"Arjuna","score":88.25}},"meta":null}',
            200,
            headers: <String, List<String>>{
              Headers.contentTypeHeader: <String>['application/json'],
            },
          );
        }
        return ResponseBody.fromString(
          '{"success":true,"message":"OK","data":{"rankingType":"WEEKLY_GROUP","periodLabel":"2026-12-14 to 2026-12-20","groupId":"g1","entries":[{"rank":1,"userId":"u1","uniqueId":"GGD-00001","devoteeName":"A","groupId":"g1","groupName":"Arjuna","score":92.50},{"rank":1,"userId":"u2","uniqueId":"GGD-00002","devoteeName":"B","groupId":"g1","groupName":"Arjuna","score":92.50},{"rank":3,"userId":"u3","uniqueId":"GGD-00003","devoteeName":"C","groupId":"g1","groupName":"Arjuna","score":84.12}]},"meta":{"page":0,"size":10,"totalElements":3,"totalPages":1}}',
          200,
          headers: <String, List<String>>{
            Headers.contentTypeHeader: <String>['application/json'],
          },
        );
      });

      final repo = DioLeaderboardRepository(dio);

      final wgRes = await repo.fetchWeeklyGroup(
        groupId: 'g1',
        weekStartDate: DateTime(2026, 12, 14),
        metricType: LeaderboardMetricType.consistency,
        full: true,
        page: 0,
        size: 10,
      );
      final board = (wgRes as LeaderboardSuccess<LeaderboardBoard>).value;
      expect(board.entries.map((e) => e.rank).toList(), <int>[1, 1, 3]);
      expect(board.entries[2].score, 84.12);
      expect(captured[0].path, '/leaderboards/weekly/group');
      expect(captured[0].queryParameters['metricType'], 'CONSISTENCY');
      expect(captured[0].queryParameters['groupId'], 'g1');
      expect(captured[0].queryParameters['weekStartDate'], '2026-12-14');
      expect(captured[0].queryParameters['full'], isTrue);

      await repo.fetchWeeklyCombined(
        weekStartDate: DateTime(2026, 12, 14),
      );
      expect(captured[1].path, '/leaderboards/weekly/combined');
      expect(captured[1].queryParameters['metricType'], 'PERCENTAGE');

      await repo.fetchMonthlyGroup(
        month: '2026-12',
        metricType: LeaderboardMetricType.consistency,
      );
      expect(captured[2].path, '/leaderboards/monthly/group');
      expect(captured[2].queryParameters.containsKey('groupId'), isFalse);
      expect(captured[2].queryParameters['month'], '2026-12');
      expect(captured[2].queryParameters['metricType'], 'CONSISTENCY');

      await repo.fetchMonthlyCombined(month: '2026-12');
      expect(captured[3].path, '/leaderboards/monthly/combined');
      expect(captured[3].queryParameters['metricType'], 'PERCENTAGE');

      final meRes = await repo.fetchMyRankings(
        metricType: LeaderboardMetricType.consistency,
      );
      final me = (meRes as LeaderboardSuccess<MyLeaderboardSummary>).value;
      expect(me.weeklyGroupRank?.rank, 2);
      expect(me.weeklyGroupRank?.score, 88.25);
      expect(captured[4].path, '/leaderboards/me');
      expect(captured[4].queryParameters['metricType'], 'CONSISTENCY');
    });

    test('maps RFC 9457 403 error when devotee requests full=true', () async {
      final dio = Dio(BaseOptions(baseUrl: 'http://10.0.2.2:8080/api/v1'));
      dio.httpClientAdapter = _FakeAdapter((options) async {
        return ResponseBody.fromString(
          '{"type":"about:blank","title":"Forbidden","status":403,"detail":"Only preachers may view full rankings.","code":"FORBIDDEN"}',
          403,
          headers: <String, List<String>>{
            Headers.contentTypeHeader: <String>['application/problem+json'],
          },
        );
      });

      final repo = DioLeaderboardRepository(dio);
      final res = await repo.fetchWeeklyCombined(full: true);
      expect(res, isA<LeaderboardError<LeaderboardBoard>>());
      expect(
        (res as LeaderboardError<LeaderboardBoard>).failure,
        isA<ForbiddenFailure>(),
      );
    });
  });
}
