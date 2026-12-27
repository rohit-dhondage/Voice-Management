import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/network/app_failure.dart';

part 'counsellor_models.freezed.dart';
part 'counsellor_models.g.dart';

/// Matches `CounsellorSummary` in `openapi.yaml` (v0.4.0).
@freezed
abstract class CounsellorSummary with _$CounsellorSummary {
  const factory CounsellorSummary({
    required String id,
    required String name,
    String? centreId,
    String? centreName,
  }) = _CounsellorSummary;

  factory CounsellorSummary.fromJson(Map<String, dynamic> json) =>
      _$CounsellorSummaryFromJson(json);
}

/// Matches `CounsellorChangeRequestData` in `openapi.yaml` (v0.4.0).
@freezed
abstract class ApiCounsellorChangeRequest with _$ApiCounsellorChangeRequest {
  const factory ApiCounsellorChangeRequest({
    required String id,
    required String devoteeId,
    required String currentCounsellorId,
    required String requestedCounsellorId,
    String? requestedCounsellorName,
    required String status,
    String? reason,
    String? decisionReason,
    required DateTime createdAt,
    DateTime? updatedAt,
  }) = _ApiCounsellorChangeRequest;

  factory ApiCounsellorChangeRequest.fromJson(Map<String, dynamic> json) =>
      _$ApiCounsellorChangeRequestFromJson(json);
}

sealed class CounsellorResult<T> {
  const CounsellorResult();
}

final class CounsellorSuccess<T> extends CounsellorResult<T> {
  const CounsellorSuccess(this.value);

  final T value;
}

final class CounsellorError<T> extends CounsellorResult<T> {
  const CounsellorError(this.failure);

  final AppFailure failure;
}
