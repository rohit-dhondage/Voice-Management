import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_env.dart';
import '../../../core/config/feature_flags.dart';
import '../../../core/network/api_response.dart';
import '../../../core/network/app_failure.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/problem_detail.dart';
import '../../../shared/models/decision_request.dart';
import '../domain/centre_transfer_models.dart';
import 'centre_transfer_dtos.dart';

/// Repository contract matching all 5 Centre Transfer endpoints in
/// `openapi.yaml` (v0.4.0).
abstract interface class CentreTransferRepository {
  /// `POST /centre-transfer-requests`
  Future<CentreTransferResult<CentreTransferRequest>> createTransferRequest(
    CentreTransferCreateDto request,
  );

  /// `GET /centre-transfer-requests/me`
  Future<CentreTransferResult<List<CentreTransferRequest>>>
      fetchMyTransferRequests();

  /// `GET /centre-transfer-requests/pending`
  Future<CentreTransferResult<List<CentreTransferRequest>>>
      fetchPendingTransferRequests({
    int page = 0,
    int size = 50,
  });

  /// `POST /centre-transfer-requests/{id}/decision` (reject requires reason)
  Future<CentreTransferResult<CentreTransferRequest>> decideTransferRequest(
    String requestId,
    DecisionRequestDto decision,
  );

  /// `GET /users/me/centre-history`
  Future<CentreTransferResult<List<AuditHistoryItem>>> fetchMyCentreHistory();
}

class MockCentreTransferRepository implements CentreTransferRepository {
  MockCentreTransferRepository({
    this.simulatedDelay = Duration.zero,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    final now = _clock().toUtc();
    _pending.add(
      CentreTransferRequest(
        id: 'ctr-pending-1',
        userId: 'u-shared-1',
        sourceCentreId: 'c-ggd',
        destinationCentreId: 'c-nyc',
        status: CentreTransferStatus.pendingCurrentCounsellor,
        reason: 'Relocating near Narhe campus',
        createdAt: now.subtract(const Duration(hours: 10)),
      ),
    );
    _history.add(
      AuditHistoryItem(
        id: 'ch-1',
        action: 'JOINED_CENTRE',
        actorId: 'system',
        actorName: 'GGD VOICE',
        newValue: 'GGD-00012',
        timestamp: now.subtract(const Duration(days: 120)),
      ),
    );
  }

  final Duration simulatedDelay;
  final DateTime Function() _clock;
  final List<CentreTransferRequest> _mine = <CentreTransferRequest>[];
  final List<CentreTransferRequest> _pending = <CentreTransferRequest>[];
  final List<AuditHistoryItem> _history = <AuditHistoryItem>[];

  Future<void> _delay() async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }
  }

  @override
  Future<CentreTransferResult<CentreTransferRequest>> createTransferRequest(
    CentreTransferCreateDto request,
  ) async {
    await _delay();
    final item = CentreTransferRequest(
      id: 'ctr-mine-${_mine.length + 1}',
      userId: 'mock-user',
      sourceCentreId: 'c-ggd',
      destinationCentreId: request.destinationCentreId,
      status: CentreTransferStatus.pendingCurrentCounsellor,
      reason: request.reason,
      createdAt: _clock().toUtc(),
    );
    _mine.insert(0, item);
    return CentreTransferSuccess<CentreTransferRequest>(item);
  }

  @override
  Future<CentreTransferResult<List<CentreTransferRequest>>>
      fetchMyTransferRequests() async {
    await _delay();
    return CentreTransferSuccess<List<CentreTransferRequest>>(
      List<CentreTransferRequest>.unmodifiable(_mine),
    );
  }

  @override
  Future<CentreTransferResult<List<CentreTransferRequest>>>
      fetchPendingTransferRequests({
    int page = 0,
    int size = 50,
  }) async {
    await _delay();
    return CentreTransferSuccess<List<CentreTransferRequest>>(
      List<CentreTransferRequest>.unmodifiable(_pending),
    );
  }

  @override
  Future<CentreTransferResult<CentreTransferRequest>> decideTransferRequest(
    String requestId,
    DecisionRequestDto decision,
  ) async {
    await _delay();
    if (decision.decision == DecisionAction.reject &&
        (decision.reason?.trim().length ?? 0) < 3) {
      return CentreTransferError<CentreTransferRequest>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Validation Failed',
            status: 400,
            detail: 'A rejection reason (at least 3 characters) is required.',
          ),
        ),
      );
    }
    final idx = _pending.indexWhere((r) => r.id == requestId);
    if (idx == -1) {
      return CentreTransferError<CentreTransferRequest>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Not Found',
            status: 404,
            detail: 'Transfer request not found.',
          ),
        ),
      );
    }
    final removed = _pending.removeAt(idx);
    final updated = CentreTransferRequest(
      id: removed.id,
      userId: removed.userId,
      sourceCentreId: removed.sourceCentreId,
      destinationCentreId: removed.destinationCentreId,
      status: decision.decision == DecisionAction.approve
          ? CentreTransferStatus.pendingDestinationPreacher
          : CentreTransferStatus.rejected,
      reason: removed.reason,
      decisionReason: decision.reason,
      createdAt: removed.createdAt,
    );
    return CentreTransferSuccess<CentreTransferRequest>(updated);
  }

  @override
  Future<CentreTransferResult<List<AuditHistoryItem>>>
      fetchMyCentreHistory() async {
    await _delay();
    return CentreTransferSuccess<List<AuditHistoryItem>>(
      List<AuditHistoryItem>.unmodifiable(_history),
    );
  }
}

class DioCentreTransferRepository implements CentreTransferRepository {
  DioCentreTransferRepository(this._dio);

  final Dio _dio;

  CentreTransferError<T> _disabled<T>() => CentreTransferError<T>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Feature Disabled',
            status: 501,
            detail: 'Centre transfer is disabled by feature flag.',
            code: 'FEATURE_DISABLED',
          ),
        ),
      );

  @override
  Future<CentreTransferResult<CentreTransferRequest>> createTransferRequest(
    CentreTransferCreateDto request,
  ) async {
    if (!FeatureFlags.centreTransfer) return _disabled<CentreTransferRequest>();
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/centre-transfer-requests',
        data: request.toJson(),
      );
      final body = response.data;
      if (body == null) {
        return const CentreTransferError<CentreTransferRequest>(
          ServerFailure(message: 'Empty response from centre transfer create.'),
        );
      }
      final wrapped = ApiResponse<CentreTransferRequest>.fromJson(
        body,
        (raw) => CentreTransferDto.fromJson(raw as Map<String, dynamic>),
      );
      return CentreTransferSuccess<CentreTransferRequest>(wrapped.data);
    } on DioException catch (err) {
      return CentreTransferError<CentreTransferRequest>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const CentreTransferError<CentreTransferRequest>(
        UnexpectedFailure(),
      );
    }
  }

  @override
  Future<CentreTransferResult<List<CentreTransferRequest>>>
      fetchMyTransferRequests() async {
    if (!FeatureFlags.centreTransfer) {
      return _disabled<List<CentreTransferRequest>>();
    }
    try {
      final response =
          await _dio.get<Map<String, dynamic>>('/centre-transfer-requests/me');
      final body = response.data;
      if (body == null) {
        return const CentreTransferError<List<CentreTransferRequest>>(
          ServerFailure(message: 'Empty response from my transfer requests.'),
        );
      }
      final wrapped = ApiResponse<List<CentreTransferRequest>>.fromJson(
        body,
        (raw) => (raw as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(CentreTransferDto.fromJson)
            .toList(growable: false),
      );
      return CentreTransferSuccess<List<CentreTransferRequest>>(wrapped.data);
    } on DioException catch (err) {
      return CentreTransferError<List<CentreTransferRequest>>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const CentreTransferError<List<CentreTransferRequest>>(
        UnexpectedFailure(),
      );
    }
  }

  @override
  Future<CentreTransferResult<List<CentreTransferRequest>>>
      fetchPendingTransferRequests({
    int page = 0,
    int size = 50,
  }) async {
    if (!FeatureFlags.centreTransfer) {
      return _disabled<List<CentreTransferRequest>>();
    }
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/centre-transfer-requests/pending',
        queryParameters: <String, dynamic>{
          'page': page,
          'size': size.clamp(1, 100),
        },
      );
      final body = response.data;
      if (body == null) {
        return const CentreTransferError<List<CentreTransferRequest>>(
          ServerFailure(
            message: 'Empty response from pending transfer requests.',
          ),
        );
      }
      final wrapped = ApiResponse<List<CentreTransferRequest>>.fromJson(
        body,
        (raw) => (raw as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(CentreTransferDto.fromJson)
            .toList(growable: false),
      );
      return CentreTransferSuccess<List<CentreTransferRequest>>(wrapped.data);
    } on DioException catch (err) {
      return CentreTransferError<List<CentreTransferRequest>>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const CentreTransferError<List<CentreTransferRequest>>(
        UnexpectedFailure(),
      );
    }
  }

  @override
  Future<CentreTransferResult<CentreTransferRequest>> decideTransferRequest(
    String requestId,
    DecisionRequestDto decision,
  ) async {
    if (!FeatureFlags.centreTransfer) return _disabled<CentreTransferRequest>();
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/centre-transfer-requests/$requestId/decision',
        data: decision.toJson(),
      );
      final body = response.data;
      if (body == null) {
        return const CentreTransferError<CentreTransferRequest>(
          ServerFailure(
            message: 'Empty response from centre transfer decision.',
          ),
        );
      }
      final wrapped = ApiResponse<CentreTransferRequest>.fromJson(
        body,
        (raw) => CentreTransferDto.fromJson(raw as Map<String, dynamic>),
      );
      return CentreTransferSuccess<CentreTransferRequest>(wrapped.data);
    } on DioException catch (err) {
      return CentreTransferError<CentreTransferRequest>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const CentreTransferError<CentreTransferRequest>(
        UnexpectedFailure(),
      );
    }
  }

  @override
  Future<CentreTransferResult<List<AuditHistoryItem>>>
      fetchMyCentreHistory() async {
    if (!FeatureFlags.centreTransfer) {
      return _disabled<List<AuditHistoryItem>>();
    }
    try {
      final response =
          await _dio.get<Map<String, dynamic>>('/users/me/centre-history');
      final body = response.data;
      if (body == null) {
        return const CentreTransferError<List<AuditHistoryItem>>(
          ServerFailure(message: 'Empty response from centre history.'),
        );
      }
      final wrapped = ApiResponse<List<AuditHistoryItem>>.fromJson(
        body,
        (raw) => (raw as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(CentreTransferDto.historyFromJson)
            .toList(growable: false),
      );
      return CentreTransferSuccess<List<AuditHistoryItem>>(wrapped.data);
    } on DioException catch (err) {
      return CentreTransferError<List<AuditHistoryItem>>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const CentreTransferError<List<AuditHistoryItem>>(
        UnexpectedFailure(),
      );
    }
  }
}

final centreTransferRepositoryProvider = Provider<CentreTransferRepository>(
  (ref) {
    if (AppEnv.useMock) {
      return MockCentreTransferRepository();
    }
    return DioCentreTransferRepository(ref.watch(dioProvider));
  },
);
