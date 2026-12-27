import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/network/api_response.dart';
import '../../../core/network/app_failure.dart';

part 'centre_models.freezed.dart';
part 'centre_models.g.dart';

/// Matches `CentreSummary` in `openapi.yaml` (v0.5.0).
@freezed
abstract class CentreSummary with _$CentreSummary {
  const factory CentreSummary({
    required String id,
    required String name,
    bool? hasActiveHeadPreacher,
  }) = _CentreSummary;

  factory CentreSummary.fromJson(Map<String, dynamic> json) =>
      _$CentreSummaryFromJson(json);
}

/// Matches `CentreDetail` in `openapi.yaml` (v0.5.0).
@freezed
abstract class CentreDetail with _$CentreDetail {
  const factory CentreDetail({
    required String id,
    required String name,
    bool? hasActiveHeadPreacher,
    String? city,
    required bool active,
  }) = _CentreDetail;

  factory CentreDetail.fromJson(Map<String, dynamic> json) =>
      _$CentreDetailFromJson(json);
}

/// Paginated centres page returned by `GET /centres`.
class CentrePage {
  const CentrePage({
    required this.items,
    required this.meta,
  });

  final List<CentreSummary> items;
  final PaginationMeta meta;
}

sealed class CentreResult<T> {
  const CentreResult();
}

final class CentreSuccess<T> extends CentreResult<T> {
  const CentreSuccess(this.value);

  final T value;
}

final class CentreError<T> extends CentreResult<T> {
  const CentreError(this.failure);

  final AppFailure failure;
}
