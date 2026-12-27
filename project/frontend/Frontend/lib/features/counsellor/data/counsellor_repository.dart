import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_env.dart';
import '../../../core/config/feature_flags.dart';
import '../../../core/network/api_response.dart';
import '../../../core/network/app_failure.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/problem_detail.dart';
import '../../../shared/models/decision_request.dart';
import '../domain/counsellor_models.dart';

/// Repository contract matching the Counsellor tag in `openapi.yaml` (v0.4.0).
abstract interface class CounsellorRepository {
  /// `GET /preachers/available`
  Future<CounsellorResult<List<CounsellorSummary>>> fetchAvailable({
    String? centreId,
    int page = 0,
    int size = 20,
  });

  /// `POST /counsellor-change-requests`
  Future<CounsellorResult<ApiCounsellorChangeRequest>> createChangeRequest({
    required String requestedCounsellorId,
    String? reason,
  });

  /// `GET /counsellor-change-requests/me`
  Future<CounsellorResult<List<ApiCounsellorChangeRequest>>> fetchMyRequests({
    int page = 0,
    int size = 20,
  });

  /// `POST /counsellor-change-requests/{id}/decision`
  /// Current assigned counsellor only. REJECT requires non-empty reason.
  Future<CounsellorResult<ApiCounsellorChangeRequest>> decideChangeRequest(
    String requestId,
    DecisionRequestDto decision,
  );

  /// `GET /counsellor-change-requests/pending` (`x-proposed: true`).
  /// Gated by [FeatureFlags.counsellorChangePendingAndWithdraw].
  Future<CounsellorResult<List<ApiCounsellorChangeRequest>>>
      fetchPendingForReview({
    int page = 0,
    int size = 20,
  });

  /// `DELETE /counsellor-change-requests/{id}` (`x-proposed: true`).
  /// Gated by [FeatureFlags.counsellorChangePendingAndWithdraw].
  Future<CounsellorResult<void>> withdrawChangeRequest(String requestId);
}

class MockCounsellorRepository implements CounsellorRepository {
  MockCounsellorRepository({
    this.simulatedDelay = Duration.zero,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final Duration simulatedDelay;
  final DateTime Function() _clock;
  int _seq = 1;

  static const List<CounsellorSummary> _preachers = <CounsellorSummary>[
    CounsellorSummary(
      id: 'preacher-1',
      name: 'HG Madhava Pr',
      centreId: 'c-ggd',
      centreName: 'GGD VOICE',
    ),
    CounsellorSummary(
      id: 'preacher-2',
      name: 'HG Gauranga Das',
      centreId: 'c-ggd',
      centreName: 'GGD VOICE',
    ),
    CounsellorSummary(
      id: 'preacher-3',
      name: 'HG Keshava Pr',
      centreId: 'c-nyc',
      centreName: 'Narhe Youth Center',
    ),
  ];

  final List<ApiCounsellorChangeRequest> _requests =
      <ApiCounsellorChangeRequest>[];

  Future<void> _delay() async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }
  }

  @override
  Future<CounsellorResult<List<CounsellorSummary>>> fetchAvailable({
    String? centreId,
    int page = 0,
    int size = 20,
  }) async {
    await _delay();
    final filtered = centreId == null || centreId.isEmpty
        ? _preachers
        : _preachers.where((p) => p.centreId == centreId).toList();
    return CounsellorSuccess<List<CounsellorSummary>>(filtered);
  }

  @override
  Future<CounsellorResult<ApiCounsellorChangeRequest>> createChangeRequest({
    required String requestedCounsellorId,
    String? reason,
  }) async {
    await _delay();
    final target = _preachers
        .where((p) => p.id == requestedCounsellorId)
        .firstOrNull;
    final created = ApiCounsellorChangeRequest(
      id: 'ccr-${_seq++}',
      devoteeId: '00000000-0000-4000-8000-000000000001',
      currentCounsellorId: 'preacher-1',
      requestedCounsellorId: requestedCounsellorId,
      requestedCounsellorName: target?.name,
      status: 'PENDING',
      reason: reason,
      createdAt: _clock().toUtc(),
    );
    _requests.insert(0, created);
    return CounsellorSuccess<ApiCounsellorChangeRequest>(created);
  }

  @override
  Future<CounsellorResult<List<ApiCounsellorChangeRequest>>> fetchMyRequests({
    int page = 0,
    int size = 20,
  }) async {
    await _delay();
    return CounsellorSuccess<List<ApiCounsellorChangeRequest>>(
      List<ApiCounsellorChangeRequest>.unmodifiable(_requests),
    );
  }

  @override
  Future<CounsellorResult<ApiCounsellorChangeRequest>> decideChangeRequest(
    String requestId,
    DecisionRequestDto decision,
  ) async {
    await _delay();
    if (decision.decision == DecisionAction.reject &&
        (decision.reason?.trim().length ?? 0) < 3) {
      return CounsellorError<ApiCounsellorChangeRequest>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Validation Failed',
            status: 400,
            detail: 'A rejection reason (minimum 3 characters) is required.',
            code: 'VALIDATION_ERROR',
          ),
        ),
      );
    }

    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx == -1) {
      return CounsellorError<ApiCounsellorChangeRequest>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Not Found',
            status: 404,
            detail: 'Counsellor change request not found.',
            code: 'RESOURCE_NOT_FOUND',
          ),
        ),
      );
    }
    final existing = _requests[idx];
    if (existing.status != 'PENDING') {
      return CounsellorError<ApiCounsellorChangeRequest>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Conflict',
            status: 409,
            detail: 'Only pending requests can be decided.',
            code: 'STATE_CONFLICT',
          ),
        ),
      );
    }

    final updated = existing.copyWith(
      status: decision.decision == DecisionAction.approve
          ? 'APPROVED'
          : 'REJECTED',
      decisionReason: decision.reason?.trim(),
      updatedAt: _clock().toUtc(),
    );
    _requests[idx] = updated;
    return CounsellorSuccess<ApiCounsellorChangeRequest>(updated);
  }

  @override
  Future<CounsellorResult<List<ApiCounsellorChangeRequest>>>
      fetchPendingForReview({
    int page = 0,
    int size = 20,
  }) async {
    if (!FeatureFlags.counsellorChangePendingAndWithdraw) {
      return const CounsellorSuccess<List<ApiCounsellorChangeRequest>>(
        <ApiCounsellorChangeRequest>[],
      );
    }
    await _delay();
    return CounsellorSuccess<List<ApiCounsellorChangeRequest>>(
      _requests.where((r) => r.status == 'PENDING').toList(growable: false),
    );
  }

  @override
  Future<CounsellorResult<void>> withdrawChangeRequest(String requestId) async {
    if (!FeatureFlags.counsellorChangePendingAndWithdraw) {
      return const CounsellorError<void>(
        ForbiddenFailure(message: 'This feature is not enabled yet.'),
      );
    }
    await _delay();
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx == -1) {
      return CounsellorError<void>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Not Found',
            status: 404,
            detail: 'Counsellor change request not found.',
            code: 'RESOURCE_NOT_FOUND',
          ),
        ),
      );
    }
    if (_requests[idx].status != 'PENDING') {
      return CounsellorError<void>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Conflict',
            status: 409,
            detail: 'Only pending requests can be withdrawn.',
            code: 'STATE_CONFLICT',
          ),
        ),
      );
    }
    _requests[idx] = _requests[idx].copyWith(
      status: 'WITHDRAWN',
      updatedAt: _clock().toUtc(),
    );
    return const CounsellorSuccess<void>(null);
  }
}

class DioCounsellorRepository implements CounsellorRepository {
  DioCounsellorRepository(this._dio);

  final Dio _dio;

  @override
  Future<CounsellorResult<List<CounsellorSummary>>> fetchAvailable({
    String? centreId,
    int page = 0,
    int size = 20,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/preachers/available',
        queryParameters: <String, dynamic>{
          if (centreId != null && centreId.isNotEmpty) 'centreId': centreId,
          'page': page,
          'size': size.clamp(1, 100),
        },
      );
      final body = response.data;
      if (body == null) {
        return const CounsellorError<List<CounsellorSummary>>(
          ServerFailure(
            message: 'Empty response from available counsellors endpoint.',
          ),
        );
      }
      final wrapped = ApiResponse<List<CounsellorSummary>>.fromJson(
        body,
        (raw) => (raw as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(CounsellorSummary.fromJson)
            .toList(growable: false),
      );
      return CounsellorSuccess<List<CounsellorSummary>>(wrapped.data);
    } on DioException catch (err) {
      return CounsellorError<List<CounsellorSummary>>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const CounsellorError<List<CounsellorSummary>>(
        UnexpectedFailure(),
      );
    }
  }

  @override
  Future<CounsellorResult<ApiCounsellorChangeRequest>> createChangeRequest({
    required String requestedCounsellorId,
    String? reason,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/counsellor-change-requests',
        data: <String, dynamic>{
          'requestedCounsellorId': requestedCounsellorId,
          if (reason != null && reason.isNotEmpty) 'reason': reason,
        },
      );
      final body = response.data;
      if (body == null) {
        return const CounsellorError<ApiCounsellorChangeRequest>(
          ServerFailure(
            message: 'Empty response from counsellor change request endpoint.',
          ),
        );
      }
      final wrapped = ApiResponse<ApiCounsellorChangeRequest>.fromJson(
        body,
        (raw) => ApiCounsellorChangeRequest.fromJson(
          raw as Map<String, dynamic>,
        ),
      );
      return CounsellorSuccess<ApiCounsellorChangeRequest>(wrapped.data);
    } on DioException catch (err) {
      return CounsellorError<ApiCounsellorChangeRequest>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const CounsellorError<ApiCounsellorChangeRequest>(
        UnexpectedFailure(),
      );
    }
  }

  @override
  Future<CounsellorResult<List<ApiCounsellorChangeRequest>>> fetchMyRequests({
    int page = 0,
    int size = 20,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/counsellor-change-requests/me',
        queryParameters: <String, dynamic>{
          'page': page,
          'size': size.clamp(1, 100),
        },
      );
      final body = response.data;
      if (body == null) {
        return const CounsellorError<List<ApiCounsellorChangeRequest>>(
          ServerFailure(
            message: 'Empty response from counsellor change requests endpoint.',
          ),
        );
      }
      final wrapped = ApiResponse<List<ApiCounsellorChangeRequest>>.fromJson(
        body,
        (raw) => (raw as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(ApiCounsellorChangeRequest.fromJson)
            .toList(growable: false),
      );
      return CounsellorSuccess<List<ApiCounsellorChangeRequest>>(wrapped.data);
    } on DioException catch (err) {
      return CounsellorError<List<ApiCounsellorChangeRequest>>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const CounsellorError<List<ApiCounsellorChangeRequest>>(
        UnexpectedFailure(),
      );
    }
  }

  @override
  Future<CounsellorResult<ApiCounsellorChangeRequest>> decideChangeRequest(
    String requestId,
    DecisionRequestDto decision,
  ) async {
    if (decision.decision == DecisionAction.reject &&
        (decision.reason?.trim().length ?? 0) < 3) {
      return CounsellorError<ApiCounsellorChangeRequest>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Validation Failed',
            status: 400,
            detail: 'A rejection reason (minimum 3 characters) is required.',
            code: 'VALIDATION_ERROR',
          ),
        ),
      );
    }
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/counsellor-change-requests/$requestId/decision',
        data: decision.toJson(),
      );
      final body = response.data;
      if (body == null) {
        return const CounsellorError<ApiCounsellorChangeRequest>(
          ServerFailure(
            message: 'Empty response from counsellor decision endpoint.',
          ),
        );
      }
      final wrapped = ApiResponse<ApiCounsellorChangeRequest>.fromJson(
        body,
        (raw) => ApiCounsellorChangeRequest.fromJson(
          raw as Map<String, dynamic>,
        ),
      );
      return CounsellorSuccess<ApiCounsellorChangeRequest>(wrapped.data);
    } on DioException catch (err) {
      return CounsellorError<ApiCounsellorChangeRequest>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const CounsellorError<ApiCounsellorChangeRequest>(
        UnexpectedFailure(),
      );
    }
  }

  @override
  Future<CounsellorResult<List<ApiCounsellorChangeRequest>>>
      fetchPendingForReview({
    int page = 0,
    int size = 20,
  }) async {
    if (!FeatureFlags.counsellorChangePendingAndWithdraw) {
      return const CounsellorSuccess<List<ApiCounsellorChangeRequest>>(
        <ApiCounsellorChangeRequest>[],
      );
    }
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/counsellor-change-requests/pending',
        queryParameters: <String, dynamic>{
          'page': page,
          'size': size.clamp(1, 100),
        },
      );
      final body = response.data;
      if (body == null) {
        return const CounsellorError<List<ApiCounsellorChangeRequest>>(
          ServerFailure(
            message: 'Empty response from pending counsellor requests endpoint.',
          ),
        );
      }
      final wrapped = ApiResponse<List<ApiCounsellorChangeRequest>>.fromJson(
        body,
        (raw) => (raw as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(ApiCounsellorChangeRequest.fromJson)
            .toList(growable: false),
      );
      return CounsellorSuccess<List<ApiCounsellorChangeRequest>>(wrapped.data);
    } on DioException catch (err) {
      return CounsellorError<List<ApiCounsellorChangeRequest>>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const CounsellorError<List<ApiCounsellorChangeRequest>>(
        UnexpectedFailure(),
      );
    }
  }

  @override
  Future<CounsellorResult<void>> withdrawChangeRequest(String requestId) async {
    if (!FeatureFlags.counsellorChangePendingAndWithdraw) {
      return const CounsellorError<void>(
        ForbiddenFailure(message: 'This feature is not enabled yet.'),
      );
    }
    try {
      await _dio.delete<void>('/counsellor-change-requests/$requestId');
      return const CounsellorSuccess<void>(null);
    } on DioException catch (err) {
      return CounsellorError<void>(AppFailure.fromDioException(err));
    } catch (_) {
      return const CounsellorError<void>(UnexpectedFailure());
    }
  }
}

final counsellorRepositoryProvider = Provider<CounsellorRepository>((ref) {
  if (AppEnv.useMock) {
    return MockCounsellorRepository();
  }
  return DioCounsellorRepository(ref.watch(dioProvider));
});
