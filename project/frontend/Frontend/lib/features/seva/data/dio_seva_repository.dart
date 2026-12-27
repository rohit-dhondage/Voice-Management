import 'package:dio/dio.dart';

import '../../../core/config/feature_flags.dart';
import '../../../core/network/api_response.dart';
import '../../../core/network/app_failure.dart';
import '../../../core/network/problem_detail.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../shared/models/decision_request.dart';
import '../../profile/domain/profile_models.dart';
import '../domain/seva_models.dart';
import 'seva_dtos.dart';
import 'seva_repository.dart';

/// Real Dio implementation matching Seva v2 in `openapi.yaml` (v0.4.0).
///
/// All `x-proposed: true` endpoints are strictly gated behind [FeatureFlags]
/// and never make network calls when their flag is `false`.
class DioSevaRepository implements SevaRepository {
  DioSevaRepository(this._dio);

  final Dio _dio;

  SevaError<T> _featureDisabled<T>(String feature) => SevaError<T>(
        AppFailure.fromProblemDetail(
          ProblemDetail(
            type: 'about:blank',
            title: 'Feature Disabled',
            status: 501,
            detail: '$feature is pending contract approval.',
            code: 'FEATURE_DISABLED',
          ),
        ),
      );

  @override
  Future<SevaResult<List<SevaCatalogueItem>>> fetchCatalogue({
    int page = 0,
    int size = 50,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/seva/catalogue',
        queryParameters: <String, dynamic>{'page': page, 'size': size},
      );
      final body = response.data;
      if (body == null) {
        return const SevaError<List<SevaCatalogueItem>>(
          ServerFailure(message: 'Empty response from Seva catalogue.'),
        );
      }
      final wrapped = ApiResponse<List<SevaCatalogueItem>>.fromJson(
        body,
        (raw) => (raw as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(SevaCatalogueItemDto.fromJson)
            .toList(growable: false),
      );
      return SevaSuccess<List<SevaCatalogueItem>>(wrapped.data);
    } on DioException catch (err) {
      return SevaError<List<SevaCatalogueItem>>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const SevaError<List<SevaCatalogueItem>>(UnexpectedFailure());
    }
  }

  @override
  Future<SevaResult<WeeklySevaRosterData>> fetchWeeklyRoster(
    DateTime weekStartDate,
  ) async {
    try {
      final monday = AppDateTimeUtils.weekStartMonday(weekStartDate);
      final response = await _dio.get<Map<String, dynamic>>(
        '/seva/roster/weekly',
        queryParameters: <String, dynamic>{
          'weekStartDate': AppDateTimeUtils.formatDateForApi(monday),
        },
      );
      final body = response.data;
      if (body == null) {
        return const SevaError<WeeklySevaRosterData>(
          ServerFailure(message: 'Empty response from weekly Seva roster.'),
        );
      }
      final wrapped = ApiResponse<WeeklySevaRosterData>.fromJson(
        body,
        (raw) => WeeklySevaRosterDataDto.fromJson(raw as Map<String, dynamic>),
      );
      return SevaSuccess<WeeklySevaRosterData>(wrapped.data);
    } on DioException catch (err) {
      return SevaError<WeeklySevaRosterData>(AppFailure.fromDioException(err));
    } catch (_) {
      return const SevaError<WeeklySevaRosterData>(UnexpectedFailure());
    }
  }

  @override
  Future<SevaResult<List<SevaAssignmentData>>> fetchMyAssignments({
    int page = 0,
    int size = 50,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/seva/assignments/me',
        queryParameters: <String, dynamic>{'page': page, 'size': size},
      );
      final body = response.data;
      if (body == null) {
        return const SevaError<List<SevaAssignmentData>>(
          ServerFailure(message: 'Empty response from Seva assignments.'),
        );
      }
      final wrapped = ApiResponse<List<SevaAssignmentData>>.fromJson(
        body,
        (raw) => (raw as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(SevaAssignmentDataDto.fromJson)
            .toList(growable: false),
      );
      return SevaSuccess<List<SevaAssignmentData>>(wrapped.data);
    } on DioException catch (err) {
      return SevaError<List<SevaAssignmentData>>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const SevaError<List<SevaAssignmentData>>(UnexpectedFailure());
    }
  }

  @override
  Future<SevaResult<SevaAssignmentData>> fetchAssignmentById(
    String assignmentId,
  ) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/seva/assignments/$assignmentId',
      );
      final body = response.data;
      if (body == null) {
        return const SevaError<SevaAssignmentData>(
          ServerFailure(message: 'Empty response from Seva assignment.'),
        );
      }
      final wrapped = ApiResponse<SevaAssignmentData>.fromJson(
        body,
        (raw) => SevaAssignmentDataDto.fromJson(raw as Map<String, dynamic>),
      );
      return SevaSuccess<SevaAssignmentData>(wrapped.data);
    } on DioException catch (err) {
      return SevaError<SevaAssignmentData>(AppFailure.fromDioException(err));
    } catch (_) {
      return const SevaError<SevaAssignmentData>(UnexpectedFailure());
    }
  }

  @override
  Future<SevaResult<SevaCompletion>> reportCompletion(
    String assignmentId,
    SevaCompletionReportRequestDto request,
  ) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/seva/assignments/$assignmentId/completion',
        data: request.toJson(),
      );
      final body = response.data;
      if (body == null) {
        return const SevaError<SevaCompletion>(
          ServerFailure(message: 'Empty response from completion report.'),
        );
      }
      final wrapped = ApiResponse<SevaCompletion>.fromJson(
        body,
        (raw) => SevaCompletionDataDto.fromJson(raw as Map<String, dynamic>),
      );
      return SevaSuccess<SevaCompletion>(wrapped.data);
    } on DioException catch (err) {
      return SevaError<SevaCompletion>(AppFailure.fromDioException(err));
    } catch (_) {
      return const SevaError<SevaCompletion>(UnexpectedFailure());
    }
  }

  @override
  Future<SevaResult<List<SevaCompletion>>> fetchMyCompletions({
    int page = 0,
    int size = 50,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/seva/completions/me',
        queryParameters: <String, dynamic>{'page': page, 'size': size},
      );
      final body = response.data;
      if (body == null) {
        return const SevaError<List<SevaCompletion>>(
          ServerFailure(message: 'Empty response from completion history.'),
        );
      }
      final wrapped = ApiResponse<List<SevaCompletion>>.fromJson(
        body,
        (raw) => (raw as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(SevaCompletionDataDto.fromJson)
            .toList(growable: false),
      );
      return SevaSuccess<List<SevaCompletion>>(wrapped.data);
    } on DioException catch (err) {
      return SevaError<List<SevaCompletion>>(AppFailure.fromDioException(err));
    } catch (_) {
      return const SevaError<List<SevaCompletion>>(UnexpectedFailure());
    }
  }

  @override
  Future<SevaResult<SevaWeekStatusData?>> fetchWeekStatus(
    DateTime weekStartDate,
  ) async {
    if (!FeatureFlags.sevaWeekStatus) {
      return const SevaSuccess<SevaWeekStatusData?>(null);
    }
    try {
      final monday = AppDateTimeUtils.weekStartMonday(weekStartDate);
      final key = AppDateTimeUtils.formatDateForApi(monday);
      final response =
          await _dio.get<Map<String, dynamic>>('/seva/weeks/$key/status');
      final body = response.data;
      if (body == null) {
        return const SevaError<SevaWeekStatusData?>(
          ServerFailure(message: 'Empty response from Seva week status.'),
        );
      }
      final wrapped = ApiResponse<SevaWeekStatusData>.fromJson(
        body,
        (raw) => SevaWeekStatusDataDto.fromJson(raw as Map<String, dynamic>),
      );
      return SevaSuccess<SevaWeekStatusData?>(wrapped.data);
    } on DioException catch (err) {
      return SevaError<SevaWeekStatusData?>(AppFailure.fromDioException(err));
    } catch (_) {
      return const SevaError<SevaWeekStatusData?>(UnexpectedFailure());
    }
  }

  @override
  Future<SevaResult<List<SevaAvailabilityItem>>> fetchAvailability(
    DateTime date,
  ) async {
    if (!FeatureFlags.sevaAvailability) {
      return const SevaSuccess<List<SevaAvailabilityItem>>(
        <SevaAvailabilityItem>[],
      );
    }
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/seva/availability',
        queryParameters: <String, dynamic>{
          'date': AppDateTimeUtils.formatDateForApi(date),
        },
      );
      final body = response.data;
      if (body == null) {
        return const SevaError<List<SevaAvailabilityItem>>(
          ServerFailure(message: 'Empty response from Seva availability.'),
        );
      }
      final wrapped = ApiResponse<List<SevaAvailabilityItem>>.fromJson(
        body,
        (raw) => (raw as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(SevaAvailabilityItemDto.fromJson)
            .toList(growable: false),
      );
      return SevaSuccess<List<SevaAvailabilityItem>>(wrapped.data);
    } on DioException catch (err) {
      return SevaError<List<SevaAvailabilityItem>>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const SevaError<List<SevaAvailabilityItem>>(UnexpectedFailure());
    }
  }

  @override
  Future<SevaResult<SevaAssignmentData>> bookSeva(
    SevaBookingCreateRequestDto request,
  ) async {
    if (!FeatureFlags.sevaDirectBooking) {
      return _featureDisabled<SevaAssignmentData>('Direct Seva booking');
    }
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/seva/bookings',
        data: request.toJson(),
      );
      final body = response.data;
      if (body == null) {
        return const SevaError<SevaAssignmentData>(
          ServerFailure(message: 'Empty response from Seva booking.'),
        );
      }
      final wrapped = ApiResponse<SevaAssignmentData>.fromJson(
        body,
        (raw) => SevaAssignmentDataDto.fromJson(raw as Map<String, dynamic>),
      );
      return SevaSuccess<SevaAssignmentData>(wrapped.data);
    } on DioException catch (err) {
      return SevaError<SevaAssignmentData>(AppFailure.fromDioException(err));
    } catch (_) {
      return const SevaError<SevaAssignmentData>(UnexpectedFailure());
    }
  }

  @override
  Future<SevaResult<SevaWeeklyProgressData?>> fetchWeeklyProgress(
    DateTime weekStartDate,
  ) async {
    if (!FeatureFlags.sevaWeeklyProgress) {
      return const SevaSuccess<SevaWeeklyProgressData?>(null);
    }
    try {
      final monday = AppDateTimeUtils.weekStartMonday(weekStartDate);
      final response = await _dio.get<Map<String, dynamic>>(
        '/seva/me/weekly-progress',
        queryParameters: <String, dynamic>{
          'weekStartDate': AppDateTimeUtils.formatDateForApi(monday),
        },
      );
      final body = response.data;
      if (body == null) {
        return const SevaError<SevaWeeklyProgressData?>(
          ServerFailure(message: 'Empty response from weekly progress.'),
        );
      }
      final wrapped = ApiResponse<SevaWeeklyProgressData>.fromJson(
        body,
        (raw) => SevaWeeklyProgressDataDto.fromJson(
          raw as Map<String, dynamic>,
        ),
      );
      return SevaSuccess<SevaWeeklyProgressData?>(wrapped.data);
    } on DioException catch (err) {
      return SevaError<SevaWeeklyProgressData?>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const SevaError<SevaWeeklyProgressData?>(UnexpectedFailure());
    }
  }

  @override
  Future<SevaResult<List<SevaReplacementCandidate>>> fetchReplacementCandidates(
    String assignmentId,
  ) async {
    if (!FeatureFlags.sevaPeerReplacement) {
      return const SevaSuccess<List<SevaReplacementCandidate>>(
        <SevaReplacementCandidate>[],
      );
    }
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/seva/assignments/$assignmentId/replacement-candidates',
      );
      final body = response.data;
      if (body == null) {
        return const SevaError<List<SevaReplacementCandidate>>(
          ServerFailure(
            message: 'Empty response from replacement candidates.',
          ),
        );
      }
      final wrapped = ApiResponse<List<SevaReplacementCandidate>>.fromJson(
        body,
        (raw) => (raw as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(
              (item) => SevaReplacementCandidate(
                id: item['id'] as String,
                uniqueId: item['uniqueId'] as String? ?? '',
                fullName: item['fullName'] as String? ?? '',
                groupName: item['groupName'] as String? ?? '',
              ),
            )
            .toList(growable: false),
      );
      return SevaSuccess<List<SevaReplacementCandidate>>(wrapped.data);
    } on DioException catch (err) {
      return SevaError<List<SevaReplacementCandidate>>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const SevaError<List<SevaReplacementCandidate>>(
        UnexpectedFailure(),
      );
    }
  }

  @override
  Future<SevaResult<List<SevaReplacementRequestData>>> sendReplacementRequests(
    String assignmentId,
    SevaReplacementRequestCreateDto request,
  ) async {
    if (!FeatureFlags.sevaPeerReplacement) {
      return _featureDisabled<List<SevaReplacementRequestData>>(
        'Peer replacement requests',
      );
    }
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/seva/assignments/$assignmentId/replacement-requests',
        data: request.toJson(),
      );
      final body = response.data;
      if (body == null) {
        return const SevaError<List<SevaReplacementRequestData>>(
          ServerFailure(message: 'Empty response from replacement request.'),
        );
      }
      final wrapped = ApiResponse<List<SevaReplacementRequestData>>.fromJson(
        body,
        (raw) => (raw as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(SevaReplacementRequestDataDto.fromJson)
            .toList(growable: false),
      );
      return SevaSuccess<List<SevaReplacementRequestData>>(wrapped.data);
    } on DioException catch (err) {
      return SevaError<List<SevaReplacementRequestData>>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const SevaError<List<SevaReplacementRequestData>>(
        UnexpectedFailure(),
      );
    }
  }

  @override
  Future<SevaResult<List<SevaReplacementRequestData>>>
      fetchIncomingReplacements({
    int page = 0,
    int size = 50,
  }) async {
    if (!FeatureFlags.sevaPeerReplacement) {
      return const SevaSuccess<List<SevaReplacementRequestData>>(
        <SevaReplacementRequestData>[],
      );
    }
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/seva/replacement-requests/incoming',
        queryParameters: <String, dynamic>{'page': page, 'size': size},
      );
      final body = response.data;
      if (body == null) {
        return const SevaError<List<SevaReplacementRequestData>>(
          ServerFailure(message: 'Empty response from incoming replacements.'),
        );
      }
      final wrapped = ApiResponse<List<SevaReplacementRequestData>>.fromJson(
        body,
        (raw) => (raw as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(SevaReplacementRequestDataDto.fromJson)
            .toList(growable: false),
      );
      return SevaSuccess<List<SevaReplacementRequestData>>(wrapped.data);
    } on DioException catch (err) {
      return SevaError<List<SevaReplacementRequestData>>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const SevaError<List<SevaReplacementRequestData>>(
        UnexpectedFailure(),
      );
    }
  }

  @override
  Future<SevaResult<List<SevaReplacementRequestData>>>
      fetchOutgoingReplacements({
    int page = 0,
    int size = 50,
  }) async {
    if (!FeatureFlags.sevaPeerReplacement) {
      return const SevaSuccess<List<SevaReplacementRequestData>>(
        <SevaReplacementRequestData>[],
      );
    }
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/seva/replacement-requests/outgoing',
        queryParameters: <String, dynamic>{'page': page, 'size': size},
      );
      final body = response.data;
      if (body == null) {
        return const SevaError<List<SevaReplacementRequestData>>(
          ServerFailure(message: 'Empty response from outgoing replacements.'),
        );
      }
      final wrapped = ApiResponse<List<SevaReplacementRequestData>>.fromJson(
        body,
        (raw) => (raw as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(SevaReplacementRequestDataDto.fromJson)
            .toList(growable: false),
      );
      return SevaSuccess<List<SevaReplacementRequestData>>(wrapped.data);
    } on DioException catch (err) {
      return SevaError<List<SevaReplacementRequestData>>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const SevaError<List<SevaReplacementRequestData>>(
        UnexpectedFailure(),
      );
    }
  }

  @override
  Future<SevaResult<SevaReplacementRequestData>> decideReplacement(
    String requestId,
    DecisionRequestDto decision,
  ) async {
    if (!FeatureFlags.sevaPeerReplacement) {
      return _featureDisabled<SevaReplacementRequestData>(
        'Peer replacement decision',
      );
    }
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/seva/replacement-requests/$requestId/decision',
        data: decision.toJson(),
      );
      final body = response.data;
      if (body == null) {
        return const SevaError<SevaReplacementRequestData>(
          ServerFailure(message: 'Empty response from replacement decision.'),
        );
      }
      final wrapped = ApiResponse<SevaReplacementRequestData>.fromJson(
        body,
        (raw) => SevaReplacementRequestDataDto.fromJson(
          raw as Map<String, dynamic>,
        ),
      );
      return SevaSuccess<SevaReplacementRequestData>(wrapped.data);
    } on DioException catch (err) {
      return SevaError<SevaReplacementRequestData>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const SevaError<SevaReplacementRequestData>(UnexpectedFailure());
    }
  }

  @override
  Future<SevaResult<SevaReplacementRequestData>> cancelReplacement(
    String requestId,
  ) async {
    if (!FeatureFlags.sevaPeerReplacement) {
      return _featureDisabled<SevaReplacementRequestData>(
        'Peer replacement cancellation',
      );
    }
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/seva/replacement-requests/$requestId/cancel',
      );
      final body = response.data;
      if (body == null) {
        return const SevaError<SevaReplacementRequestData>(
          ServerFailure(message: 'Empty response from replacement cancel.'),
        );
      }
      final wrapped = ApiResponse<SevaReplacementRequestData>.fromJson(
        body,
        (raw) => SevaReplacementRequestDataDto.fromJson(
          raw as Map<String, dynamic>,
        ),
      );
      return SevaSuccess<SevaReplacementRequestData>(wrapped.data);
    } on DioException catch (err) {
      return SevaError<SevaReplacementRequestData>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const SevaError<SevaReplacementRequestData>(UnexpectedFailure());
    }
  }

  @override
  Future<SevaResult<List<AuditHistoryItem>>> fetchAssignmentHistory(
    String assignmentId,
  ) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/seva/assignments/$assignmentId/history',
      );
      final body = response.data;
      if (body == null) {
        return const SevaError<List<AuditHistoryItem>>(
          ServerFailure(message: 'Empty response from assignment history.'),
        );
      }
      final wrapped = ApiResponse<List<AuditHistoryItem>>.fromJson(
        body,
        (raw) => (raw as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(
              (m) => AuditHistoryItem(
                id: m['id'] as String? ?? '',
                action: m['action'] as String? ?? '',
                actorId: m['actorId'] as String? ?? '',
                actorName: m['actorName'] as String?,
                previousValue: m['previousValue']?.toString(),
                newValue: m['newValue']?.toString(),
                reason: m['reason'] as String?,
                timestamp: AppDateTimeUtils.parseUtcTimestamp(
                  m['timestamp'] as String,
                ),
              ),
            )
            .toList(growable: false),
      );
      return SevaSuccess<List<AuditHistoryItem>>(wrapped.data);
    } on DioException catch (err) {
      return SevaError<List<AuditHistoryItem>>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const SevaError<List<AuditHistoryItem>>(UnexpectedFailure());
    }
  }
}
