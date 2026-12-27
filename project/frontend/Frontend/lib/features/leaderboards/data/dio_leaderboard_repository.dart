import 'package:dio/dio.dart';

import '../../../core/network/api_response.dart';
import '../../../core/network/app_failure.dart';
import '../../../core/utils/date_time_utils.dart';
import '../domain/leaderboard_models.dart';
import 'leaderboard_dtos.dart';
import 'leaderboard_repository.dart';

/// Real Dio implementation matching the Leaderboards module in
/// `api-contract/openapi.yaml` (v0.4.0).
class DioLeaderboardRepository implements LeaderboardRepository {
  DioLeaderboardRepository(this._dio);

  final Dio _dio;

  Future<LeaderboardResult<LeaderboardBoard>> _getBoard(
    String path, {
    required Map<String, dynamic> queryParameters,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        path,
        queryParameters: queryParameters,
      );
      final body = response.data;
      if (body == null) {
        return const LeaderboardError<LeaderboardBoard>(
          ServerFailure(message: 'Empty response from leaderboard endpoint.'),
        );
      }
      final wrapped = ApiResponse<LeaderboardDataDto>.fromJson(
        body,
        (raw) => LeaderboardDataDto.fromJson(raw as Map<String, dynamic>),
      );
      return LeaderboardSuccess<LeaderboardBoard>(
        wrapped.data.toDomain(meta: wrapped.meta),
      );
    } on DioException catch (err) {
      return LeaderboardError<LeaderboardBoard>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const LeaderboardError<LeaderboardBoard>(UnexpectedFailure());
    }
  }

  @override
  Future<LeaderboardResult<LeaderboardBoard>> fetchWeeklyGroup({
    String? groupId,
    DateTime? weekStartDate,
    LeaderboardMetricType metricType = LeaderboardMetricType.percentage,
    bool full = false,
    int page = 0,
    int size = 20,
  }) {
    final params = <String, dynamic>{
      if (groupId != null) 'groupId': groupId,
      if (weekStartDate != null)
        'weekStartDate': AppDateTimeUtils.formatDateForApi(weekStartDate),
      'metricType': metricType.apiValue,
      'full': full,
      'page': page,
      'size': size,
    };
    return _getBoard('/leaderboards/weekly/group', queryParameters: params);
  }

  @override
  Future<LeaderboardResult<LeaderboardBoard>> fetchWeeklyCombined({
    DateTime? weekStartDate,
    LeaderboardMetricType metricType = LeaderboardMetricType.percentage,
    bool full = false,
    int page = 0,
    int size = 20,
  }) {
    final params = <String, dynamic>{
      if (weekStartDate != null)
        'weekStartDate': AppDateTimeUtils.formatDateForApi(weekStartDate),
      'metricType': metricType.apiValue,
      'full': full,
      'page': page,
      'size': size,
    };
    return _getBoard(
      '/leaderboards/weekly/combined',
      queryParameters: params,
    );
  }

  @override
  Future<LeaderboardResult<LeaderboardBoard>> fetchMonthlyGroup({
    String? groupId,
    String? month,
    LeaderboardMetricType metricType = LeaderboardMetricType.percentage,
    bool full = false,
    int page = 0,
    int size = 20,
  }) {
    final params = <String, dynamic>{
      if (groupId != null) 'groupId': groupId,
      if (month != null) 'month': month,
      'metricType': metricType.apiValue,
      'full': full,
      'page': page,
      'size': size,
    };
    return _getBoard('/leaderboards/monthly/group', queryParameters: params);
  }

  @override
  Future<LeaderboardResult<LeaderboardBoard>> fetchMonthlyCombined({
    String? month,
    LeaderboardMetricType metricType = LeaderboardMetricType.percentage,
    bool full = false,
    int page = 0,
    int size = 20,
  }) {
    final params = <String, dynamic>{
      if (month != null) 'month': month,
      'metricType': metricType.apiValue,
      'full': full,
      'page': page,
      'size': size,
    };
    return _getBoard(
      '/leaderboards/monthly/combined',
      queryParameters: params,
    );
  }

  @override
  Future<LeaderboardResult<MyLeaderboardSummary>> fetchMyRankings({
    LeaderboardMetricType metricType = LeaderboardMetricType.percentage,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/leaderboards/me',
        queryParameters: <String, dynamic>{
          'metricType': metricType.apiValue,
        },
      );
      final body = response.data;
      if (body == null) {
        return const LeaderboardError<MyLeaderboardSummary>(
          ServerFailure(
            message: 'Empty response from my rankings endpoint.',
          ),
        );
      }
      final wrapped = ApiResponse<MyLeaderboardDataDto>.fromJson(
        body,
        (raw) => MyLeaderboardDataDto.fromJson(raw as Map<String, dynamic>),
      );
      return LeaderboardSuccess<MyLeaderboardSummary>(wrapped.data.toDomain());
    } on DioException catch (err) {
      return LeaderboardError<MyLeaderboardSummary>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const LeaderboardError<MyLeaderboardSummary>(UnexpectedFailure());
    }
  }
}
