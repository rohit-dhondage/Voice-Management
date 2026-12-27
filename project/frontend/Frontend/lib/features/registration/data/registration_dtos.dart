import '../../../core/session/session_models.dart';
import '../../../core/utils/date_time_utils.dart';
import '../domain/registration_models.dart';

/// Request DTO matching `DevoteeRegistrationRequest` in `openapi.yaml` (v0.2.0).
class DevoteeRegistrationRequestDto {
  const DevoteeRegistrationRequestDto({
    required this.verificationToken,
    required this.fullName,
    this.email,
    required this.centreId,
    required this.groupId,
    required this.counsellorId,
    required this.residenceStatus,
    this.profilePhotoUrl,
  });

  final String verificationToken;
  final String fullName;
  final String? email;
  final String centreId;
  final String groupId;
  final String counsellorId;
  final ResidenceStatus residenceStatus;
  final String? profilePhotoUrl;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'verificationToken': verificationToken,
        'fullName': fullName,
        'email': email,
        'centreId': centreId,
        'groupId': groupId,
        'counsellorId': counsellorId,
        'residenceStatus': residenceStatus.apiValue,
        'profilePhotoUrl': profilePhotoUrl,
      };
}

/// Request DTO matching `PreacherOnboardingRequest` in `openapi.yaml` (v0.4.0).
class PreacherOnboardingRequestDto {
  const PreacherOnboardingRequestDto({
    required this.verificationToken,
    required this.fullName,
    this.email,
    required this.centreId,
  });

  final String verificationToken;
  final String fullName;
  final String? email;
  final String centreId;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'verificationToken': verificationToken,
        'fullName': fullName,
        if (email != null && email!.isNotEmpty) 'email': email,
        'centreId': centreId,
      };
}

/// Request DTO matching `DevoteeRegistrationResubmitRequest` in `openapi.yaml` (v0.2.0).
class DevoteeRegistrationResubmitRequestDto {
  const DevoteeRegistrationResubmitRequestDto({
    required this.fullName,
    this.email,
    required this.centreId,
    required this.groupId,
    required this.counsellorId,
    required this.residenceStatus,
    this.profilePhotoUrl,
  });

  final String fullName;
  final String? email;
  final String centreId;
  final String groupId;
  final String counsellorId;
  final ResidenceStatus residenceStatus;
  final String? profilePhotoUrl;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'fullName': fullName,
        'email': email,
        'centreId': centreId,
        'groupId': groupId,
        'counsellorId': counsellorId,
        'residenceStatus': residenceStatus.apiValue,
        'profilePhotoUrl': profilePhotoUrl,
      };
}

/// Response DTO matching `RegistrationStatusData` in `openapi.yaml` (v0.5.0).
class RegistrationStatusDataDto {
  const RegistrationStatusDataDto({
    required this.id,
    required this.status,
    required this.submittedAt,
    this.applicantType = 'DEVOTEE',
    this.reviewedByType,
    this.rejectionReason,
    this.reviewedAt,
  });

  final String id;
  final String status;
  final String applicantType;
  final String? reviewedByType;
  final String? rejectionReason;
  final DateTime submittedAt;
  final DateTime? reviewedAt;

  factory RegistrationStatusDataDto.fromJson(Map<String, dynamic> json) {
    final rawReviewedAt = json['reviewedAt'] as String?;
    return RegistrationStatusDataDto(
      id: json['id'] as String,
      status: json['status'] as String,
      applicantType: json['applicantType'] as String? ?? 'DEVOTEE',
      reviewedByType: json['reviewedByType'] as String?,
      rejectionReason: json['rejectionReason'] as String?,
      submittedAt: AppDateTimeUtils.parseUtcTimestamp(
        json['submittedAt'] as String,
      ),
      reviewedAt: rawReviewedAt != null
          ? AppDateTimeUtils.parseUtcTimestamp(rawReviewedAt)
          : null,
    );
  }

  RegistrationStatusRecord toDomain() => RegistrationStatusRecord(
        id: id,
        status: RegistrationWorkflowStatus.fromApi(status),
        applicantType: applicantType,
        reviewedByType: reviewedByType,
        rejectionReason: rejectionReason,
        submittedAt: submittedAt,
        reviewedAt: reviewedAt,
      );
}

/// Response DTO matching `RegistrationOptionsData` in `openapi.yaml` (v0.2.0).
class RegistrationOptionsDataDto {
  const RegistrationOptionsDataDto({
    required this.centres,
    required this.groups,
    required this.counsellors,
    required this.residenceStatuses,
  });

  final List<CentreOption> centres;
  final List<GroupOption> groups;
  final List<CounsellorOption> counsellors;
  final List<ResidenceStatus> residenceStatuses;

  factory RegistrationOptionsDataDto.fromJson(Map<String, dynamic> json) {
    final rawCentres = json['centres'] as List<dynamic>? ?? const <dynamic>[];
    final rawGroups = json['groups'] as List<dynamic>? ?? const <dynamic>[];
    final rawCounsellors =
        json['counsellors'] as List<dynamic>? ?? const <dynamic>[];
    final rawStatuses =
        json['residenceStatuses'] as List<dynamic>? ?? const <dynamic>[];

    return RegistrationOptionsDataDto(
      centres: rawCentres
          .whereType<Map<String, dynamic>>()
          .map(
            (item) => CentreOption(
              id: item['id'] as String,
              name: item['name'] as String,
            ),
          )
          .toList(growable: false),
      groups: rawGroups
          .whereType<Map<String, dynamic>>()
          .map(
            (item) => GroupOption(
              id: item['id'] as String,
              name: item['name'] as String,
            ),
          )
          .toList(growable: false),
      counsellors: rawCounsellors
          .whereType<Map<String, dynamic>>()
          .map(
            (item) => CounsellorOption(
              id: item['id'] as String,
              name: item['name'] as String,
              centreId: item['centreId'] as String? ?? '',
              centreName: item['centreName'] as String? ?? '',
            ),
          )
          .toList(growable: false),
      residenceStatuses: rawStatuses
          .whereType<String>()
          .map(ResidenceStatus.fromApi)
          .toList(growable: false),
    );
  }

  RegistrationOptions toDomain() => RegistrationOptions(
        centres: centres,
        groups: groups,
        counsellors: counsellors,
        residenceStatuses: residenceStatuses,
      );
}
