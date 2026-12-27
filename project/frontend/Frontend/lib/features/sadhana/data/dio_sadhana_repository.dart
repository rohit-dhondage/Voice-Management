import 'package:dio/dio.dart';

import '../../../core/config/feature_flags.dart';
import '../../../core/network/api_response.dart';
import '../../../core/network/app_failure.dart';
import '../../../core/utils/date_time_utils.dart';
import '../domain/sadhana_models.dart';
import 'sadhana_dtos.dart';
import 'sadhana_repository.dart';

/// Real Dio implementation of [SadhanaRepository] matching `openapi.yaml` (v0.4.0).
/// Proposed endpoints (`/sadhana/me/stats`, `/sadhana/me/entries/{id}/audit-history`)
/// stay strictly gated behind [FeatureFlags].
class DioSadhanaRepository implements SadhanaRepository {
  DioSadhanaRepository(this._dio);

  final Dio _dio;

  @override
  Future<SadhanaResult<List<SadhanaActivityDefinition>>> fetchActivities({
    String? groupId,
  }) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        '/sadhana/activities',
        queryParameters: <String, dynamic>{
          if (groupId != null && groupId.isNotEmpty) 'groupId': groupId,
        },
      );
      final body = res.data;
      if (body == null) {
        return const SadhanaError<List<SadhanaActivityDefinition>>(
          ServerFailure(message: 'Empty response from activities endpoint.'),
        );
      }
      final wrapped = ApiResponse<List<SadhanaActivityDefinition>>.fromJson(
        body,
        (raw) => (raw as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map((j) => SadhanaActivityDefinitionDto.fromJson(j).toDomain())
            .toList(growable: false),
      );
      return SadhanaSuccess<List<SadhanaActivityDefinition>>(wrapped.data);
    } on DioException catch (err) {
      return SadhanaError<List<SadhanaActivityDefinition>>(
        AppFailure.fromDioException(err),
      );
    } catch (err, st) {
      return SadhanaError<List<SadhanaActivityDefinition>>(
        AppFailure.fromUnexpected(err, st, context: 'GET /sadhana/activities'),
      );
    }
  }

  @override
  Future<SadhanaResult<SadhanaWeek>> fetchCurrentWeek() async {
    try {
      final res =
          await _dio.get<Map<String, dynamic>>('/sadhana/me/current-week');
      final body = res.data;
      if (body == null) {
        return const SadhanaError<SadhanaWeek>(
          ServerFailure(message: 'Empty response from current-week endpoint.'),
        );
      }
      final wrapped = ApiResponse<SadhanaWeek>.fromJson(
        body,
        (raw) => SadhanaWeekDto.fromJson(raw as Map<String, dynamic>).toDomain(),
      );
      return SadhanaSuccess<SadhanaWeek>(wrapped.data);
    } on DioException catch (err) {
      return SadhanaError<SadhanaWeek>(AppFailure.fromDioException(err));
    } catch (err, st) {
      return SadhanaError<SadhanaWeek>(
        AppFailure.fromUnexpected(
          err,
          st,
          context: 'GET /sadhana/me/current-week',
        ),
      );
    }
  }

  @override
  Future<SadhanaResult<SadhanaWeek>> fetchWeek(DateTime weekStartDate) async {
    final param = AppDateTimeUtils.formatDateForApi(
      AppDateTimeUtils.weekStartMonday(weekStartDate),
    );
    try {
      final res =
          await _dio.get<Map<String, dynamic>>('/sadhana/me/weeks/$param');
      final body = res.data;
      if (body == null) {
        return const SadhanaError<SadhanaWeek>(
          ServerFailure(message: 'Empty response from week endpoint.'),
        );
      }
      final wrapped = ApiResponse<SadhanaWeek>.fromJson(
        body,
        (raw) => SadhanaWeekDto.fromJson(raw as Map<String, dynamic>).toDomain(),
      );
      return SadhanaSuccess<SadhanaWeek>(wrapped.data);
    } on DioException catch (err) {
      return SadhanaError<SadhanaWeek>(AppFailure.fromDioException(err));
    } catch (err, st) {
      return SadhanaError<SadhanaWeek>(
        AppFailure.fromUnexpected(err, st, context: 'GET /sadhana/me/weeks/$param'),
      );
    }
  }

  @override
  Future<SadhanaResult<SadhanaEntry>> createEntry(
    SadhanaEntryCreateRequestDto request,
  ) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/sadhana/me/entries',
        data: request.toJson(),
      );
      final body = res.data;
      if (body == null) {
        return const SadhanaError<SadhanaEntry>(
          ServerFailure(message: 'Empty response from create entry endpoint.'),
        );
      }
      final wrapped = ApiResponse<SadhanaEntry>.fromJson(
        body,
        (raw) =>
            SadhanaEntryDto.fromJson(raw as Map<String, dynamic>).toDomain(),
      );
      return SadhanaSuccess<SadhanaEntry>(wrapped.data);
    } on DioException catch (err) {
      return SadhanaError<SadhanaEntry>(AppFailure.fromDioException(err));
    } catch (_) {
      return const SadhanaError<SadhanaEntry>(UnexpectedFailure());
    }
  }

  @override
  Future<SadhanaResult<SadhanaEntry>> correctEntry(
    String entryId,
    SadhanaEntryCorrectRequestDto request,
  ) async {
    try {
      final res = await _dio.patch<Map<String, dynamic>>(
        '/sadhana/me/entries/$entryId',
        data: request.toJson(),
      );
      final body = res.data;
      if (body == null) {
        return const SadhanaError<SadhanaEntry>(
          ServerFailure(message: 'Empty response from correct entry endpoint.'),
        );
      }
      final wrapped = ApiResponse<SadhanaEntry>.fromJson(
        body,
        (raw) =>
            SadhanaEntryDto.fromJson(raw as Map<String, dynamic>).toDomain(),
      );
      return SadhanaSuccess<SadhanaEntry>(wrapped.data);
    } on DioException catch (err) {
      return SadhanaError<SadhanaEntry>(AppFailure.fromDioException(err));
    } catch (_) {
      return const SadhanaError<SadhanaEntry>(UnexpectedFailure());
    }
  }

  @override
  Future<SadhanaResult<SadhanaHistoryPage>> fetchHistory({
    DateTime? fromDate,
    DateTime? toDate,
    int page = 0,
    int size = 20,
  }) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        '/sadhana/me/history',
        queryParameters: <String, dynamic>{
          if (fromDate != null)
            'fromDate': AppDateTimeUtils.formatDateForApi(fromDate),
          if (toDate != null)
            'toDate': AppDateTimeUtils.formatDateForApi(toDate),
          'page': page,
          'size': size.clamp(1, 100),
        },
      );
      final body = res.data;
      if (body == null) {
        return const SadhanaError<SadhanaHistoryPage>(
          ServerFailure(message: 'Empty response from history endpoint.'),
        );
      }
      final wrapped = ApiResponse<List<SadhanaEntry>>.fromJson(
        body,
        (raw) => (raw as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map((j) => SadhanaEntryDto.fromJson(j).toDomain())
            .toList(growable: false),
      );
      return SadhanaSuccess<SadhanaHistoryPage>(
        SadhanaHistoryPage(
          entries: wrapped.data,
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
      return SadhanaError<SadhanaHistoryPage>(AppFailure.fromDioException(err));
    } catch (err, st) {
      return SadhanaError<SadhanaHistoryPage>(
        AppFailure.fromUnexpected(err, st, context: 'GET /sadhana/me/history'),
      );
    }
  }

  @override
  Future<SadhanaResult<SadhanaScoreSummary>> fetchScoreSummary() async {
    try {
      final res =
          await _dio.get<Map<String, dynamic>>('/sadhana/me/score-summary');
      final body = res.data;
      if (body == null) {
        return const SadhanaError<SadhanaScoreSummary>(
          ServerFailure(message: 'Empty response from score summary endpoint.'),
        );
      }
      final wrapped = ApiResponse<SadhanaScoreSummary>.fromJson(
        body,
        (raw) {
          final m = raw as Map<String, dynamic>;
          return SadhanaScoreSummary(
            currentWeekScore: (m['currentWeekScore'] as num).toDouble(),
            currentMonthAverage: (m['currentMonthAverage'] as num).toDouble(),
          );
        },
      );
      return SadhanaSuccess<SadhanaScoreSummary>(wrapped.data);
    } on DioException catch (err) {
      return SadhanaError<SadhanaScoreSummary>(
        AppFailure.fromDioException(err),
      );
    } catch (err, st) {
      return SadhanaError<SadhanaScoreSummary>(
        AppFailure.fromUnexpected(
          err,
          st,
          context: 'GET /sadhana/me/score-summary',
        ),
      );
    }
  }

  @override
  Future<SadhanaResult<SadhanaStats?>> fetchStats({String? month}) async {
    if (!FeatureFlags.sadhanaStats) {
      return const SadhanaSuccess<SadhanaStats?>(null);
    }
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        '/sadhana/me/stats',
        queryParameters: <String, dynamic>{
          if (month != null && month.isNotEmpty) 'month': month,
        },
      );
      final body = res.data;
      if (body == null) {
        return const SadhanaError<SadhanaStats?>(
          ServerFailure(message: 'Empty response from stats endpoint.'),
        );
      }
      final wrapped = ApiResponse<SadhanaStats>.fromJson(
        body,
        (raw) =>
            SadhanaStatsDto.fromJson(raw as Map<String, dynamic>).toDomain(),
      );
      return SadhanaSuccess<SadhanaStats?>(wrapped.data);
    } on DioException catch (err) {
      return SadhanaError<SadhanaStats?>(AppFailure.fromDioException(err));
    } catch (err, st) {
      return SadhanaError<SadhanaStats?>(
        AppFailure.fromUnexpected(err, st, context: 'GET /sadhana/me/stats'),
      );
    }
  }

  @override
  Future<SadhanaResult<List<SadhanaAuditItem>>> fetchEntryAuditHistory(
    String entryId,
  ) async {
    if (!FeatureFlags.sadhanaAuditHistory) {
      return const SadhanaSuccess<List<SadhanaAuditItem>>(
        <SadhanaAuditItem>[],
      );
    }
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        '/sadhana/me/entries/$entryId/audit-history',
      );
      final body = res.data;
      if (body == null) {
        return const SadhanaError<List<SadhanaAuditItem>>(
          ServerFailure(message: 'Empty response from audit history endpoint.'),
        );
      }
      final wrapped = ApiResponse<List<SadhanaAuditItem>>.fromJson(
        body,
        (raw) => (raw as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(
              (a) => SadhanaAuditItem(
                id: a['id'] as String,
                action: a['action'] as String,
                actorName: a['actorName'] as String? ?? '',
                previousValue: a['previousValue'] as String?,
                newValue: a['newValue'] as String?,
                reason: a['reason'] as String?,
                timestamp: AppDateTimeUtils.parseUtcTimestamp(
                  a['timestamp'] as String,
                ),
              ),
            )
            .toList(growable: false),
      );
      return SadhanaSuccess<List<SadhanaAuditItem>>(wrapped.data);
    } on DioException catch (err) {
      return SadhanaError<List<SadhanaAuditItem>>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const SadhanaError<List<SadhanaAuditItem>>(UnexpectedFailure());
    }
  }
}
