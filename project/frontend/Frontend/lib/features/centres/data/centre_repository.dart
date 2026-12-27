import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_env.dart';
import '../../../core/network/api_response.dart';
import '../../../core/network/app_failure.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/problem_detail.dart';
import '../domain/centre_models.dart';

/// Repository contract matching the Centres tag in `openapi.yaml` (v0.4.0).
abstract interface class CentreRepository {
  /// `GET /centres` (public, paginated)
  Future<CentreResult<CentrePage>> fetchCentres({
    int page = 0,
    int size = 20,
  });

  /// `GET /centres/{id}` (authenticated)
  Future<CentreResult<CentreDetail>> fetchCentreById(String id);
}

/// Deterministic mock implementation used when `USE_MOCK=true`.
class MockCentreRepository implements CentreRepository {
  MockCentreRepository({
    this.simulatedDelay = Duration.zero,
  });

  final Duration simulatedDelay;

  static const List<CentreDetail> _seed = <CentreDetail>[
    CentreDetail(
      id: 'c-ggd',
      name: 'GGD VOICE',
      city: 'Pune',
      active: true,
    ),
    CentreDetail(
      id: 'c-nyc',
      name: 'Narhe Youth Center',
      city: 'Pune',
      active: true,
    ),
    CentreDetail(
      id: 'c-pvg',
      name: 'PVG VOICE',
      city: 'Pune',
      active: true,
    ),
  ];

  Future<void> _delay() async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }
  }

  @override
  Future<CentreResult<CentrePage>> fetchCentres({
    int page = 0,
    int size = 20,
  }) async {
    await _delay();
    final safeSize = size.clamp(1, 100);
    final start = (page * safeSize).clamp(0, _seed.length);
    final end = (start + safeSize).clamp(0, _seed.length);
    final slice = _seed
        .sublist(start, end)
        .map((c) => CentreSummary(id: c.id, name: c.name))
        .toList(growable: false);
    final totalPages =
        _seed.isEmpty ? 0 : ((_seed.length - 1) ~/ safeSize) + 1;

    return CentreSuccess<CentrePage>(
      CentrePage(
        items: slice,
        meta: PaginationMeta(
          page: page,
          size: safeSize,
          totalElements: _seed.length,
          totalPages: totalPages,
        ),
      ),
    );
  }

  @override
  Future<CentreResult<CentreDetail>> fetchCentreById(String id) async {
    await _delay();
    final found = _seed.where((c) => c.id == id).firstOrNull;
    if (found == null) {
      return CentreError<CentreDetail>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Not Found',
            status: 404,
            detail: 'The requested centre could not be found.',
            code: 'RESOURCE_NOT_FOUND',
          ),
        ),
      );
    }
    return CentreSuccess<CentreDetail>(found);
  }
}

/// Real Dio implementation calling `/api/v1/centres`.
class DioCentreRepository implements CentreRepository {
  DioCentreRepository(this._dio);

  final Dio _dio;

  @override
  Future<CentreResult<CentrePage>> fetchCentres({
    int page = 0,
    int size = 20,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/centres',
        queryParameters: <String, dynamic>{
          'page': page,
          'size': size.clamp(1, 100),
        },
      );
      final body = response.data;
      if (body == null) {
        return const CentreError<CentrePage>(
          ServerFailure(message: 'Empty response from centres endpoint.'),
        );
      }
      final wrapped = ApiResponse<List<CentreSummary>>.fromJson(
        body,
        (raw) => (raw as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(CentreSummary.fromJson)
            .toList(growable: false),
      );
      return CentreSuccess<CentrePage>(
        CentrePage(
          items: wrapped.data,
          meta: wrapped.meta ??
              PaginationMeta(
                page: page,
                size: size,
                totalElements: wrapped.data.length,
                totalPages: wrapped.data.isEmpty ? 0 : 1,
              ),
        ),
      );
    } on DioException catch (err) {
      return CentreError<CentrePage>(AppFailure.fromDioException(err));
    } catch (_) {
      return const CentreError<CentrePage>(UnexpectedFailure());
    }
  }

  @override
  Future<CentreResult<CentreDetail>> fetchCentreById(String id) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/centres/$id');
      final body = response.data;
      if (body == null) {
        return const CentreError<CentreDetail>(
          ServerFailure(message: 'Empty response from centre details endpoint.'),
        );
      }
      final wrapped = ApiResponse<CentreDetail>.fromJson(
        body,
        (raw) => CentreDetail.fromJson(raw as Map<String, dynamic>),
      );
      return CentreSuccess<CentreDetail>(wrapped.data);
    } on DioException catch (err) {
      return CentreError<CentreDetail>(AppFailure.fromDioException(err));
    } catch (_) {
      return const CentreError<CentreDetail>(UnexpectedFailure());
    }
  }
}

final centreRepositoryProvider = Provider<CentreRepository>((ref) {
  if (AppEnv.useMock) {
    return MockCentreRepository();
  }
  return DioCentreRepository(ref.watch(dioProvider));
});

/// Convenience provider for the active centres list (first page, max size 100).
final centresListProvider = FutureProvider<List<CentreSummary>>((ref) async {
  final result = await ref.watch(centreRepositoryProvider).fetchCentres(
        page: 0,
        size: 100,
      );
  return switch (result) {
    CentreSuccess(:final value) => value.items,
    CentreError(:final failure) => throw failure,
  };
});
