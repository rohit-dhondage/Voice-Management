/// Exact role enum from `UserProfile.role` in `openapi.yaml` (v0.4.0).
///
/// IM is a designation flag (`SessionUser.isIm`) on a `DEVOTEE` account —
/// never a separate role and never a `PREACHER`.
enum UserRole {
  devotee('DEVOTEE', 'Devotee'),
  preacher('PREACHER', 'Preacher');

  const UserRole(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static UserRole fromApi(String value) {
    return UserRole.values.firstWhere(
      (role) => role.apiValue == value,
      orElse: () => UserRole.devotee,
    );
  }
}

/// Exact account status enum from `UserProfile.accountStatus` in `openapi.yaml` (v0.2.0).
enum AccountStatus {
  pendingApproval('PENDING_APPROVAL', 'Pending Approval'),
  active('ACTIVE', 'Active'),
  rejected('REJECTED', 'Rejected'),
  suspended('SUSPENDED', 'Suspended'),
  deactivated('DEACTIVATED', 'Deactivated');

  const AccountStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static AccountStatus fromApi(String value) {
    return AccountStatus.values.firstWhere(
      (status) => status.apiValue == value,
      orElse: () => AccountStatus.pendingApproval,
    );
  }
}

/// Exact residence status enum from `UserProfile.residenceStatus` in `openapi.yaml` (v0.2.0).
enum ResidenceStatus {
  activeResident('ACTIVE_RESIDENT', 'Active Resident'),
  nonResident('NON_RESIDENT', 'Non-resident'),
  temporarilyInactive('TEMPORARILY_INACTIVE', 'Temporarily Inactive');

  const ResidenceStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static ResidenceStatus fromApi(String value) {
    return ResidenceStatus.values.firstWhere(
      (status) => status.apiValue == value,
      orElse: () => ResidenceStatus.activeResident,
    );
  }
}

/// Lightweight authenticated session representation derived from server profile.
///
/// NOTE: Never assign privileges from client payloads in production; in Task 3+
/// this will be populated strictly from authenticated API responses.
class SessionUser {
  const SessionUser({
    required this.id,
    required this.uniqueId,
    required this.fullName,
    required this.role,
    required this.accountStatus,
    required this.residenceStatus,
    required this.centreName,
    required this.groupName,
    this.isIm = false,
    this.onBreak = false,
    this.dailySadhanaReminderEnabled = true,
    this.rejectionReason,
  }) : assert(
          !(role == UserRole.preacher && isIm),
          'A preacher can never hold an active IM designation.',
        );

  final String id;
  final String uniqueId;
  final String fullName;
  final UserRole role;
  final AccountStatus accountStatus;
  final ResidenceStatus residenceStatus;
  final String centreName;
  final String groupName;
  final bool isIm;
  final bool onBreak;
  final bool dailySadhanaReminderEnabled;
  final String? rejectionReason;

  bool get isActive => accountStatus == AccountStatus.active;
  bool get isPreacher => role == UserRole.preacher;
}

/// Auth/session state driving `go_router` redirects and role-based shell tabs.
sealed class AuthSessionState {
  const AuthSessionState();
}

final class UnauthenticatedSession extends AuthSessionState {
  const UnauthenticatedSession();
}

final class AuthenticatedSession extends AuthSessionState {
  const AuthenticatedSession(
    this.user, {
    this.accessToken,
    this.refreshToken,
  });

  final SessionUser user;
  final String? accessToken;
  final String? refreshToken;
}
