import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/network/app_failure.dart';
import '../../centres/domain/centre_models.dart';
import '../../counsellor/domain/counsellor_models.dart';
import '../../groups/domain/group_models.dart';

part 'user_models.freezed.dart';
part 'user_models.g.dart';

/// Authenticated user profile matching `UserProfile` in `openapi.yaml` (v0.5.0).
///
/// Nullable `allOf` wrappers (`group`, `counsellor`) are mapped as nullable
/// Dart fields (`GroupSummary?`, `CounsellorSummary?`).
@freezed
abstract class ApiUserProfile with _$ApiUserProfile {
  const factory ApiUserProfile({
    required String id,
    required String uniqueId,
    required String fullName,
    String? email,
    required String mobileNumber,
    required String role,
    @Default(false) bool isIm,
    @Default(false) bool isCentreHead,
    @Default(false) bool onBreak,
    @Default(true) bool dailySadhanaReminderEnabled,
    CentreSummary? centre,
    GroupSummary? group,
    CounsellorSummary? counsellor,
    required String residenceStatus,
    required String accountStatus,
    String? rejectionReason,
    String? profilePhotoUrl,
    required DateTime createdAt,
  }) = _ApiUserProfile;

  factory ApiUserProfile.fromJson(Map<String, dynamic> json) =>
      _$ApiUserProfileFromJson(json);
}

/// Request DTO matching `NotificationSettingsRequest` in `openapi.yaml` (v0.4.0).
@freezed
abstract class NotificationSettingsPayload with _$NotificationSettingsPayload {
  const factory NotificationSettingsPayload({
    required bool dailySadhanaReminderEnabled,
  }) = _NotificationSettingsPayload;

  factory NotificationSettingsPayload.fromJson(Map<String, dynamic> json) =>
      _$NotificationSettingsPayloadFromJson(json);
}

sealed class UserResult<T> {
  const UserResult();
}

final class UserSuccess<T> extends UserResult<T> {
  const UserSuccess(this.value);

  final T value;
}

final class UserError<T> extends UserResult<T> {
  const UserError(this.failure);

  final AppFailure failure;
}
