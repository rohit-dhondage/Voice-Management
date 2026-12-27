import '../../../core/network/app_failure.dart';
import '../../../core/session/session_models.dart';

class ProfileCentreSummary {
  const ProfileCentreSummary({
    required this.id,
    required this.name,
  });

  final String id;
  final String name;
}

class ProfileGroupSummary {
  const ProfileGroupSummary({
    required this.id,
    required this.name,
  });

  final String id;
  final String name;
}

class ProfileCounsellorSummary {
  const ProfileCounsellorSummary({
    required this.id,
    required this.name,
    this.centreId,
    this.centreName,
  });

  final String id;
  final String name;
  final String? centreId;
  final String? centreName;
}

/// Authenticated user profile matching `UserProfile` in `openapi.yaml` (v0.5.0).
/// Never exposes passwords, OTPs, or refresh tokens.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.uniqueId,
    required this.fullName,
    this.email,
    required this.mobileNumber,
    required this.role,
    this.isIm = false,
    this.isCentreHead = false,
    this.onBreak = false,
    this.dailySadhanaReminderEnabled = true,
    this.centre,
    this.group,
    this.counsellor,
    required this.residenceStatus,
    required this.accountStatus,
    this.rejectionReason,
    this.profilePhotoUrl,
    required this.createdAt,
  });

  final String id;
  final String uniqueId;
  final String fullName;
  final String? email;
  final String mobileNumber;
  final UserRole role;
  final bool isIm;
  final bool isCentreHead;
  final bool onBreak;
  final bool dailySadhanaReminderEnabled;
  final ProfileCentreSummary? centre;
  final ProfileGroupSummary? group;
  final ProfileCounsellorSummary? counsellor;
  final ResidenceStatus residenceStatus;
  final AccountStatus accountStatus;
  final String? rejectionReason;
  final String? profilePhotoUrl;
  final DateTime createdAt;

  String get initials {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList(growable: false);
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  UserProfile copyWith({
    String? fullName,
    String? email,
    String? mobileNumber,
    bool? dailySadhanaReminderEnabled,
    bool? onBreak,
    String? profilePhotoUrl,
    bool clearProfilePhotoUrl = false,
  }) {
    return UserProfile(
      id: id,
      uniqueId: uniqueId,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      mobileNumber: mobileNumber ?? this.mobileNumber,
      role: role,
      isIm: isIm,
      isCentreHead: isCentreHead,
      onBreak: onBreak ?? this.onBreak,
      dailySadhanaReminderEnabled:
          dailySadhanaReminderEnabled ?? this.dailySadhanaReminderEnabled,
      centre: centre,
      group: group,
      counsellor: counsellor,
      residenceStatus: residenceStatus,
      accountStatus: accountStatus,
      rejectionReason: rejectionReason,
      profilePhotoUrl: clearProfilePhotoUrl
          ? null
          : (profilePhotoUrl ?? this.profilePhotoUrl),
      createdAt: createdAt,
    );
  }
}

/// Audit entry matching `AuditHistoryItem` in `openapi.yaml` (v0.5.0).
class AuditHistoryItem {
  const AuditHistoryItem({
    required this.id,
    required this.action,
    required this.actorId,
    this.actorName,
    this.actorType,
    this.previousValue,
    this.newValue,
    this.reason,
    required this.timestamp,
  });

  final String id;
  final String action;
  final String actorId;
  final String? actorName;
  /// `DEVOTEE`, `PREACHER`, `DEVELOPER`, `SYSTEM`, or `null`.
  final String? actorType;
  final String? previousValue;
  final String? newValue;
  final String? reason;
  final DateTime timestamp;
}

/// Exact status enum from `CounsellorChangeRequestData.status` (v0.4.0).
enum CounsellorChangeStatus {
  pending('PENDING', 'Pending Current Counsellor'),
  approved('APPROVED', 'Approved'),
  rejected('REJECTED', 'Rejected'),
  withdrawn('WITHDRAWN', 'Withdrawn');

  const CounsellorChangeStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

/// Matches `CounsellorChangeRequestData` in `openapi.yaml` (v0.2.0).
class CounsellorChangeRequest {
  const CounsellorChangeRequest({
    required this.id,
    required this.devoteeId,
    required this.currentCounsellorId,
    required this.requestedCounsellorId,
    this.requestedCounsellorName,
    required this.status,
    this.reason,
    this.decisionReason,
    required this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String devoteeId;
  final String currentCounsellorId;
  final String requestedCounsellorId;
  final String? requestedCounsellorName;
  final CounsellorChangeStatus status;
  final String? reason;
  final String? decisionReason;
  final DateTime createdAt;
  final DateTime? updatedAt;
}

/// Exact status enum from `CentreTransferRequestData.status` (`x-proposed: true`).
enum CentreTransferStatus {
  pendingCurrentCounsellor(
    'PENDING_CURRENT_COUNSELLOR',
    'Awaiting Current Counsellor',
  ),
  pendingDestinationPreacher(
    'PENDING_DESTINATION_PREACHER',
    'Awaiting Destination Preacher',
  ),
  approved('APPROVED', 'Approved'),
  rejected('REJECTED', 'Rejected');

  const CentreTransferStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

/// Matches `CentreTransferRequestData` in `openapi.yaml` (v0.2.0, `x-proposed: true`).
class CentreTransferRequest {
  const CentreTransferRequest({
    required this.id,
    required this.userId,
    required this.sourceCentreId,
    required this.destinationCentreId,
    required this.status,
    this.reason,
    this.decisionReason,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String sourceCentreId;
  final String destinationCentreId;
  final CentreTransferStatus status;
  final String? reason;
  final String? decisionReason;
  final DateTime createdAt;
}

sealed class ProfileResult<T> {
  const ProfileResult();
}

final class ProfileSuccess<T> extends ProfileResult<T> {
  const ProfileSuccess(this.value);

  final T value;
}

final class ProfileError<T> extends ProfileResult<T> {
  const ProfileError(this.failure);

  final AppFailure failure;
}
