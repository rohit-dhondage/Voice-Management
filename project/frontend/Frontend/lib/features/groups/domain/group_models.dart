import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/network/app_failure.dart';

part 'group_models.freezed.dart';
part 'group_models.g.dart';

/// Matches `GroupSummary` in `openapi.yaml` (v0.4.0).
@freezed
abstract class GroupSummary with _$GroupSummary {
  const factory GroupSummary({
    required String id,
    required String name,
  }) = _GroupSummary;

  factory GroupSummary.fromJson(Map<String, dynamic> json) =>
      _$GroupSummaryFromJson(json);
}

sealed class GroupResult<T> {
  const GroupResult();
}

final class GroupSuccess<T> extends GroupResult<T> {
  const GroupSuccess(this.value);

  final T value;
}

final class GroupError<T> extends GroupResult<T> {
  const GroupError(this.failure);

  final AppFailure failure;
}
