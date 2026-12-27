import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sadhna_tracker/core/network/app_failure.dart';
import 'package:sadhna_tracker/features/centres/data/centre_repository.dart';
import 'package:sadhna_tracker/features/centres/domain/centre_models.dart';
import 'package:sadhna_tracker/features/groups/data/group_repository.dart';
import 'package:sadhna_tracker/features/groups/domain/group_models.dart';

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
  group('Centre models & repositories', () {
    test('deserializes CentreSummary and CentreDetail JSON', () {
      final summary = CentreSummary.fromJson(<String, dynamic>{
        'id': 'c-1',
        'name': 'GGD VOICE',
      });
      final detail = CentreDetail.fromJson(<String, dynamic>{
        'id': 'c-1',
        'name': 'GGD VOICE',
        'city': null,
        'active': true,
      });

      expect(summary.name, 'GGD VOICE');
      expect(detail.city, isNull);
      expect(detail.active, isTrue);
    });

    test('MockCentreRepository paginates and returns 404 on unknown id',
        () async {
      final repo = MockCentreRepository();
      final pageRes = await repo.fetchCentres(page: 0, size: 2);
      final page = (pageRes as CentreSuccess<CentrePage>).value;
      expect(page.items.length, 2);
      expect(page.meta.totalElements, 3);
      expect(page.meta.hasNextPage, isTrue);

      final missing = await repo.fetchCentreById('nonexistent');
      expect(missing, isA<CentreError<CentreDetail>>());
      expect((missing as CentreError<CentreDetail>).failure,
          isA<NotFoundFailure>());
    });

    test('DioCentreRepository parses wrapped response and maps 404', () async {
      final dio = Dio(BaseOptions(baseUrl: 'http://10.0.2.2:8080/api/v1'));
      dio.httpClientAdapter = _FakeAdapter((options) async {
        if (options.path == '/centres') {
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":[{"id":"c-1","name":"GGD VOICE"}],"meta":{"page":0,"size":20,"totalElements":1,"totalPages":1}}',
            200,
            headers: <String, List<String>>{
              Headers.contentTypeHeader: <String>['application/json'],
            },
          );
        }
        return ResponseBody.fromString(
          '{"type":"about:blank","title":"Not Found","status":404,"detail":"Missing"}',
          404,
          headers: <String, List<String>>{
            Headers.contentTypeHeader: <String>['application/problem+json'],
          },
        );
      });

      final repo = DioCentreRepository(dio);
      final listRes = await repo.fetchCentres();
      expect(listRes, isA<CentreSuccess<CentrePage>>());
      expect((listRes as CentreSuccess<CentrePage>).value.items.single.name,
          'GGD VOICE');

      final notFound = await repo.fetchCentreById('missing');
      expect((notFound as CentreError<CentreDetail>).failure,
          isA<NotFoundFailure>());
    });
  });

  group('Group models & repositories', () {
    test('MockGroupRepository returns all four groups', () async {
      final repo = MockGroupRepository();
      final res = await repo.fetchGroups();
      final groups = (res as GroupSuccess<List<GroupSummary>>).value;
      expect(groups.length, 4);
      expect(groups.map((g) => g.name), contains('Yudhishtir'));
    });

    test('DioGroupRepository parses wrapped group list', () async {
      final dio = Dio(BaseOptions(baseUrl: 'http://10.0.2.2:8080/api/v1'));
      dio.httpClientAdapter = _FakeAdapter((_) async {
        return ResponseBody.fromString(
          '{"success":true,"message":"OK","data":[{"id":"g-1","name":"Nakula"}],"meta":null}',
          200,
          headers: <String, List<String>>{
            Headers.contentTypeHeader: <String>['application/json'],
          },
        );
      });

      final repo = DioGroupRepository(dio);
      final res = await repo.fetchGroups();
      expect((res as GroupSuccess<List<GroupSummary>>).value.single.name,
          'Nakula');
    });
  });
}
