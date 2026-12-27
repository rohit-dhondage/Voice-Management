import 'package:dio/dio.dart';

import '../../../core/config/feature_flags.dart';
import '../../../core/network/api_response.dart';
import '../../../core/network/app_failure.dart';
import '../../../core/network/problem_detail.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../shared/models/decision_request.dart';
import '../../seva/data/seva_dtos.dart';
import '../../seva/domain/seva_models.dart';
import '../domain/im_models.dart';
import 'im_dtos.dart';
import 'im_repository.dart';

/// Real Dio implementation matching IM v2 in `openapi.yaml` (v0.4.0).
///
/// All `x-proposed: true` endpoints are strictly gated behind [FeatureFlags]
/// and never make network requests when their flag is `false`.
class DioImRepository implements ImRepository {
  DioImRepository(this._dio);

  final Dio _dio;

  ImError<T> _featureDisabled<T>(String feature) => ImError<T>(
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
  Future<ImResult<ImDashboardData>> fetchDashboard() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/im/dashboard');
      final body = response.data;
      if (body == null) {
        return const ImError<ImDashboardData>(
          ServerFailure(message: 'Empty response from IM dashboard.'),
        );
      }
      final wrapped = ApiResponse<ImDashboardData>.fromJson(
        body,
        (raw) => ImDashboardDataDto.fromJson(raw as Map<String, dynamic>),
      );
      return ImSuccess<ImDashboardData>(wrapped.data);
    } on DioException catch (err) {
      return ImError<ImDashboardData>(AppFailure.fromDioException(err));
    } catch (_) {
      return const ImError<ImDashboardData>(UnexpectedFailure());
    }
  }

  @override
  Future<ImResult<List<SevaCatalogueItem>>> fetchCatalogue() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/seva/catalogue',
        queryParameters: const <String, dynamic>{'page': 0, 'size': 100},
      );
      final body = response.data;
      if (body == null) {
        return const ImError<List<SevaCatalogueItem>>(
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
      return ImSuccess<List<SevaCatalogueItem>>(wrapped.data);
    } on DioException catch (err) {
      return ImError<List<SevaCatalogueItem>>(AppFailure.fromDioException(err));
    } catch (_) {
      return const ImError<List<SevaCatalogueItem>>(UnexpectedFailure());
    }
  }

  @override
  Future<ImResult<SevaCatalogueItem>> updateSevaCapacity(
    String sevaId,
    ImSevaCapacityUpdateRequestDto request,
  ) async {
    try {
      final response = await _dio.patch<Map<String, dynamic>>(
        '/im/seva/catalogue/$sevaId',
        data: request.toJson(),
      );
      final body = response.data;
      if (body == null) {
        return const ImError<SevaCatalogueItem>(
          ServerFailure(message: 'Empty response from capacity update.'),
        );
      }
      final wrapped = ApiResponse<SevaCatalogueItem>.fromJson(
        body,
        (raw) => SevaCatalogueItemDto.fromJson(raw as Map<String, dynamic>),
      );
      return ImSuccess<SevaCatalogueItem>(wrapped.data);
    } on DioException catch (err) {
      return ImError<SevaCatalogueItem>(AppFailure.fromDioException(err));
    } catch (_) {
      return const ImError<SevaCatalogueItem>(UnexpectedFailure());
    }
  }

  @override
  Future<ImResult<SevaAssignmentData>> createAssignment(
    SevaAssignmentCreateRequestDto request,
  ) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/im/seva/assignments',
        data: request.toJson(),
      );
      final body = response.data;
      if (body == null) {
        return const ImError<SevaAssignmentData>(
          ServerFailure(message: 'Empty response from assignment creation.'),
        );
      }
      final wrapped = ApiResponse<SevaAssignmentData>.fromJson(
        body,
        (raw) => SevaAssignmentDataDto.fromJson(raw as Map<String, dynamic>),
      );
      return ImSuccess<SevaAssignmentData>(wrapped.data);
    } on DioException catch (err) {
      return ImError<SevaAssignmentData>(AppFailure.fromDioException(err));
    } catch (_) {
      return const ImError<SevaAssignmentData>(UnexpectedFailure());
    }
  }

  @override
  Future<ImResult<SevaAssignmentData>> updateAssignment(
    String assignmentId,
    SevaAssignmentUpdateRequestDto request,
  ) async {
    try {
      final response = await _dio.patch<Map<String, dynamic>>(
        '/im/seva/assignments/$assignmentId',
        data: request.toJson(),
      );
      final body = response.data;
      if (body == null) {
        return const ImError<SevaAssignmentData>(
          ServerFailure(message: 'Empty response from assignment update.'),
        );
      }
      final wrapped = ApiResponse<SevaAssignmentData>.fromJson(
        body,
        (raw) => SevaAssignmentDataDto.fromJson(raw as Map<String, dynamic>),
      );
      return ImSuccess<SevaAssignmentData>(wrapped.data);
    } on DioException catch (err) {
      return ImError<SevaAssignmentData>(AppFailure.fromDioException(err));
    } catch (_) {
      return const ImError<SevaAssignmentData>(UnexpectedFailure());
    }
  }

  @override
  Future<ImResult<List<SevaCompletion>>> fetchPendingCompletions({
    int page = 0,
    int size = 50,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/im/seva/completions/pending',
        queryParameters: <String, dynamic>{'page': page, 'size': size},
      );
      final body = response.data;
      if (body == null) {
        return const ImError<List<SevaCompletion>>(
          ServerFailure(message: 'Empty response from pending completions.'),
        );
      }
      final wrapped = ApiResponse<List<SevaCompletion>>.fromJson(
        body,
        (raw) => (raw as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(SevaCompletionDataDto.fromJson)
            .toList(growable: false),
      );
      return ImSuccess<List<SevaCompletion>>(wrapped.data);
    } on DioException catch (err) {
      return ImError<List<SevaCompletion>>(AppFailure.fromDioException(err));
    } catch (_) {
      return const ImError<List<SevaCompletion>>(UnexpectedFailure());
    }
  }

  @override
  Future<ImResult<SevaCompletion>> decideCompletion(
    String completionId,
    DecisionRequestDto decision,
  ) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/im/seva/completions/$completionId/decision',
        data: decision.toJson(),
      );
      final body = response.data;
      if (body == null) {
        return const ImError<SevaCompletion>(
          ServerFailure(message: 'Empty response from completion decision.'),
        );
      }
      final wrapped = ApiResponse<SevaCompletion>.fromJson(
        body,
        (raw) => SevaCompletionDataDto.fromJson(raw as Map<String, dynamic>),
      );
      return ImSuccess<SevaCompletion>(wrapped.data);
    } on DioException catch (err) {
      return ImError<SevaCompletion>(AppFailure.fromDioException(err));
    } catch (_) {
      return const ImError<SevaCompletion>(UnexpectedFailure());
    }
  }

  @override
  Future<ImResult<List<SevaShortageItem>>> fetchShortages({
    DateTime? fromDate,
    DateTime? toDate,
    int page = 0,
    int size = 50,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/im/seva/shortages',
        queryParameters: <String, dynamic>{
          if (fromDate != null)
            'fromDate': AppDateTimeUtils.formatDateForApi(fromDate),
          if (toDate != null)
            'toDate': AppDateTimeUtils.formatDateForApi(toDate),
          'page': page,
          'size': size,
        },
      );
      final body = response.data;
      if (body == null) {
        return const ImError<List<SevaShortageItem>>(
          ServerFailure(message: 'Empty response from Seva shortages.'),
        );
      }
      final wrapped = ApiResponse<List<SevaShortageItem>>.fromJson(
        body,
        (raw) => (raw as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(SevaShortageItemDto.fromJson)
            .toList(growable: false),
      );
      return ImSuccess<List<SevaShortageItem>>(wrapped.data);
    } on DioException catch (err) {
      return ImError<List<SevaShortageItem>>(AppFailure.fromDioException(err));
    } catch (_) {
      return const ImError<List<SevaShortageItem>>(UnexpectedFailure());
    }
  }

  @override
  Future<ImResult<ImAppointmentData>> resignAppointment() async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/im/appointments/resign',
      );
      final body = response.data;
      if (body == null) {
        return const ImError<ImAppointmentData>(
          ServerFailure(message: 'Empty response from IM resignation.'),
        );
      }
      final wrapped = ApiResponse<ImAppointmentData>.fromJson(
        body,
        (raw) => ImAppointmentDataDto.fromJson(raw as Map<String, dynamic>),
      );
      return ImSuccess<ImAppointmentData>(wrapped.data);
    } on DioException catch (err) {
      return ImError<ImAppointmentData>(AppFailure.fromDioException(err));
    } catch (_) {
      return const ImError<ImAppointmentData>(UnexpectedFailure());
    }
  }

  @override
  Future<ImResult<List<SevaAvailabilityItem>>> fetchDayTable(
    DateTime date,
  ) async {
    if (!FeatureFlags.imDayTable) {
      return const ImSuccess<List<SevaAvailabilityItem>>(
        <SevaAvailabilityItem>[],
      );
    }
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/im/seva/day',
        queryParameters: <String, dynamic>{
          'date': AppDateTimeUtils.formatDateForApi(date),
        },
      );
      final body = response.data;
      if (body == null) {
        return const ImError<List<SevaAvailabilityItem>>(
          ServerFailure(message: 'Empty response from IM day table.'),
        );
      }
      final wrapped = ApiResponse<List<SevaAvailabilityItem>>.fromJson(
        body,
        (raw) => (raw as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(SevaAvailabilityItemDto.fromJson)
            .toList(growable: false),
      );
      return ImSuccess<List<SevaAvailabilityItem>>(wrapped.data);
    } on DioException catch (err) {
      return ImError<List<SevaAvailabilityItem>>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const ImError<List<SevaAvailabilityItem>>(UnexpectedFailure());
    }
  }

  @override
  Future<ImResult<List<ImDevoteeLookupItem>>> fetchDevotees({
    DateTime? date,
    String? sevaId,
    bool? needsSeva,
    int page = 0,
    int size = 50,
  }) async {
    if (!FeatureFlags.imDevoteeLookup) {
      return const ImSuccess<List<ImDevoteeLookupItem>>(
        <ImDevoteeLookupItem>[],
      );
    }
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/im/devotees',
        queryParameters: <String, dynamic>{
          if (date != null) 'date': AppDateTimeUtils.formatDateForApi(date),
          if (sevaId != null) 'sevaId': sevaId,
          if (needsSeva != null) 'needsSeva': needsSeva,
          'page': page,
          'size': size,
        },
      );
      final body = response.data;
      if (body == null) {
        return const ImError<List<ImDevoteeLookupItem>>(
          ServerFailure(message: 'Empty response from IM devotee lookup.'),
        );
      }
      final wrapped = ApiResponse<List<ImDevoteeLookupItem>>.fromJson(
        body,
        (raw) => (raw as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(ImDevoteeLookupItemDto.fromJson)
            .toList(growable: false),
      );
      return ImSuccess<List<ImDevoteeLookupItem>>(wrapped.data);
    } on DioException catch (err) {
      return ImError<List<ImDevoteeLookupItem>>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const ImError<List<ImDevoteeLookupItem>>(UnexpectedFailure());
    }
  }

  @override
  Future<ImResult<void>> endDevoteeBreak(String devoteeId) async {
    if (!FeatureFlags.imDevoteeLookup) {
      return _featureDisabled<void>('Ending devotee break');
    }
    try {
      await _dio.post<Map<String, dynamic>>(
        '/im/devotees/$devoteeId/break/end',
      );
      return const ImSuccess<void>(null);
    } on DioException catch (err) {
      return ImError<void>(AppFailure.fromDioException(err));
    } catch (_) {
      return const ImError<void>(UnexpectedFailure());
    }
  }

  @override
  Future<ImResult<SevaCatalogueItem>> createCustomSeva(
    CustomSevaCreateRequestDto request,
  ) async {
    if (!FeatureFlags.imCustomSeva) {
      return _featureDisabled<SevaCatalogueItem>('Custom Seva creation');
    }
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/im/seva/custom',
        data: request.toJson(),
      );
      final body = response.data;
      if (body == null) {
        return const ImError<SevaCatalogueItem>(
          ServerFailure(message: 'Empty response from custom Seva creation.'),
        );
      }
      final wrapped = ApiResponse<SevaCatalogueItem>.fromJson(
        body,
        (raw) => SevaCatalogueItemDto.fromJson(raw as Map<String, dynamic>),
      );
      return ImSuccess<SevaCatalogueItem>(wrapped.data);
    } on DioException catch (err) {
      return ImError<SevaCatalogueItem>(AppFailure.fromDioException(err));
    } catch (_) {
      return const ImError<SevaCatalogueItem>(UnexpectedFailure());
    }
  }

  @override
  Future<ImResult<SevaCatalogueItem>> updateCustomSeva(
    String sevaId,
    CustomSevaUpdateRequestDto request,
  ) async {
    if (!FeatureFlags.imCustomSeva) {
      return _featureDisabled<SevaCatalogueItem>('Custom Seva update');
    }
    try {
      final response = await _dio.patch<Map<String, dynamic>>(
        '/im/seva/custom/$sevaId',
        data: request.toJson(),
      );
      final body = response.data;
      if (body == null) {
        return const ImError<SevaCatalogueItem>(
          ServerFailure(message: 'Empty response from custom Seva update.'),
        );
      }
      final wrapped = ApiResponse<SevaCatalogueItem>.fromJson(
        body,
        (raw) => SevaCatalogueItemDto.fromJson(raw as Map<String, dynamic>),
      );
      return ImSuccess<SevaCatalogueItem>(wrapped.data);
    } on DioException catch (err) {
      return ImError<SevaCatalogueItem>(AppFailure.fromDioException(err));
    } catch (_) {
      return const ImError<SevaCatalogueItem>(UnexpectedFailure());
    }
  }

  @override
  Future<ImResult<ImAppointmentData?>> fetchCurrentAppointment({
    String? centreId,
  }) async {
    if (!FeatureFlags.imAppointments) {
      return const ImSuccess<ImAppointmentData?>(null);
    }
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/im/appointments/current',
        queryParameters: <String, dynamic>{
          if (centreId != null) 'centreId': centreId,
        },
      );
      final body = response.data;
      if (body == null) {
        return const ImError<ImAppointmentData?>(
          ServerFailure(message: 'Empty response from current appointment.'),
        );
      }
      final wrapped = ApiResponse<ImAppointmentData>.fromJson(
        body,
        (raw) => ImAppointmentDataDto.fromJson(raw as Map<String, dynamic>),
      );
      return ImSuccess<ImAppointmentData?>(wrapped.data);
    } on DioException catch (err) {
      return ImError<ImAppointmentData?>(AppFailure.fromDioException(err));
    } catch (_) {
      return const ImError<ImAppointmentData?>(UnexpectedFailure());
    }
  }

  @override
  Future<ImResult<List<ImAppointmentData>>> fetchAppointmentHistory({
    String? centreId,
    int page = 0,
    int size = 50,
  }) async {
    if (!FeatureFlags.imAppointments) {
      return const ImSuccess<List<ImAppointmentData>>(<ImAppointmentData>[]);
    }
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/im/appointments/history',
        queryParameters: <String, dynamic>{
          if (centreId != null) 'centreId': centreId,
          'page': page,
          'size': size,
        },
      );
      final body = response.data;
      if (body == null) {
        return const ImError<List<ImAppointmentData>>(
          ServerFailure(message: 'Empty response from appointment history.'),
        );
      }
      final wrapped = ApiResponse<List<ImAppointmentData>>.fromJson(
        body,
        (raw) => (raw as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(ImAppointmentDataDto.fromJson)
            .toList(growable: false),
      );
      return ImSuccess<List<ImAppointmentData>>(wrapped.data);
    } on DioException catch (err) {
      return ImError<List<ImAppointmentData>>(AppFailure.fromDioException(err));
    } catch (_) {
      return const ImError<List<ImAppointmentData>>(UnexpectedFailure());
    }
  }

  @override
  Future<ImResult<ImAppointmentData>> appointIm(
    ImAppointmentCreateRequestDto request,
  ) async {
    if (!FeatureFlags.imAppointments) {
      return _featureDisabled<ImAppointmentData>('IM appointment creation');
    }
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/im/appointments',
        data: request.toJson(),
      );
      final body = response.data;
      if (body == null) {
        return const ImError<ImAppointmentData>(
          ServerFailure(message: 'Empty response from IM appointment.'),
        );
      }
      final wrapped = ApiResponse<ImAppointmentData>.fromJson(
        body,
        (raw) => ImAppointmentDataDto.fromJson(raw as Map<String, dynamic>),
      );
      return ImSuccess<ImAppointmentData>(wrapped.data);
    } on DioException catch (err) {
      return ImError<ImAppointmentData>(AppFailure.fromDioException(err));
    } catch (_) {
      return const ImError<ImAppointmentData>(UnexpectedFailure());
    }
  }

  @override
  Future<ImResult<ImAppointmentData>> terminateAppointment(
    String appointmentId, {
    ImAppointmentTerminateRequestDto? request,
  }) async {
    if (!FeatureFlags.imAppointments) {
      return _featureDisabled<ImAppointmentData>('IM appointment termination');
    }
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/im/appointments/$appointmentId/terminate',
        data: request?.toJson(),
      );
      final body = response.data;
      if (body == null) {
        return const ImError<ImAppointmentData>(
          ServerFailure(message: 'Empty response from termination.'),
        );
      }
      final wrapped = ApiResponse<ImAppointmentData>.fromJson(
        body,
        (raw) => ImAppointmentDataDto.fromJson(raw as Map<String, dynamic>),
      );
      return ImSuccess<ImAppointmentData>(wrapped.data);
    } on DioException catch (err) {
      return ImError<ImAppointmentData>(AppFailure.fromDioException(err));
    } catch (_) {
      return const ImError<ImAppointmentData>(UnexpectedFailure());
    }
  }
}
