import '../../../core/network/app_failure.dart';
import '../../../core/session/session_models.dart';

/// Exact status enum from `RegistrationStatusData.status` in `openapi.yaml` (v0.2.0).
enum RegistrationWorkflowStatus {
  pending('PENDING', 'Pending Approval'),
  approved('APPROVED', 'Approved'),
  rejected('REJECTED', 'Rejected');

  const RegistrationWorkflowStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static RegistrationWorkflowStatus fromApi(String value) {
    return RegistrationWorkflowStatus.values.firstWhere(
      (status) => status.apiValue == value,
      orElse: () => RegistrationWorkflowStatus.pending,
    );
  }
}

class CentreOption {
  const CentreOption({
    required this.id,
    required this.name,
  });

  final String id;
  final String name;
}

class GroupOption {
  const GroupOption({
    required this.id,
    required this.name,
  });

  final String id;
  final String name;
}

class CounsellorOption {
  const CounsellorOption({
    required this.id,
    required this.name,
    required this.centreId,
    required this.centreName,
  });

  final String id;
  final String name;
  final String centreId;
  final String centreName;
}

class RegistrationOptions {
  const RegistrationOptions({
    required this.centres,
    required this.groups,
    required this.counsellors,
    required this.residenceStatuses,
  });

  final List<CentreOption> centres;
  final List<GroupOption> groups;
  final List<CounsellorOption> counsellors;
  final List<ResidenceStatus> residenceStatuses;
}

class RegistrationStatusRecord {
  const RegistrationStatusRecord({
    required this.id,
    required this.status,
    required this.submittedAt,
    this.applicantType = 'DEVOTEE',
    this.reviewedByType,
    this.rejectionReason,
    this.reviewedAt,
  });

  final String id;
  final RegistrationWorkflowStatus status;
  /// `DEVOTEE` or `PREACHER` (v0.5.0).
  final String applicantType;
  /// `PREACHER`, `DEVELOPER`, or `null` (v0.5.0).
  final String? reviewedByType;
  final String? rejectionReason;
  final DateTime submittedAt;
  final DateTime? reviewedAt;
}

/// Preserved client-side draft values so rejected applicants can edit and
/// resubmit cleanly without retyping every field.
class RegistrationDraft {
  const RegistrationDraft({
    this.fullName = '',
    this.email = '',
    this.centreId,
    this.groupId,
    this.counsellorId,
    this.residenceStatus = ResidenceStatus.activeResident,
    this.profilePhotoUrl,
  });

  final String fullName;
  final String email;
  final String? centreId;
  final String? groupId;
  final String? counsellorId;
  final ResidenceStatus residenceStatus;
  final String? profilePhotoUrl;
}

sealed class RegistrationResult<T> {
  const RegistrationResult();
}

final class RegistrationSuccess<T> extends RegistrationResult<T> {
  const RegistrationSuccess(this.value);

  final T value;
}

final class RegistrationError<T> extends RegistrationResult<T> {
  const RegistrationError(this.failure);

  final AppFailure failure;
}
