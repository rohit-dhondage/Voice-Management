import 'package:flutter/foundation.dart';

import 'app_env.dart';

/// Central toggle file for endpoints from `api-contract/openapi.yaml` (v0.4.0).
///
/// Design:
/// - Every flag has its own named `static const bool <name>Approved` constant so
///   the team can flip a single endpoint on/off in one line once approved or
///   paused.
/// - Effective value is always:
///   `approvedConstant || (kDebugMode && AppEnv.useMock && AppEnv.enableProposed)`
///   so an approved endpoint works against the real backend and in release
///   builds, while `--dart-define=ENABLE_PROPOSED=true` still turns everything
///   on in debug mock mode.
///
/// Note on v0.4.0 status:
/// Zero endpoints remain marked `x-proposed: true` in `openapi.yaml` v0.4.0
/// (so all `*Approved` constants below were flipped to `true` in commit
/// `42b294a`). However, several `summary` strings in `openapi.yaml` still carry
/// `[PROPOSED - PENDING APPROVAL]`; flip the matching `*Approved` constant to
/// `false` if any endpoint is not yet deployed on your backend.
abstract final class FeatureFlags {
  /// True only in debug builds with `USE_MOCK=true` and `ENABLE_PROPOSED=true`.
  static bool get proposedOverrideActive =>
      kDebugMode && AppEnv.useMock && AppEnv.enableProposed;

  /// Pure resolver evaluating `approved || (isDebug && useMock && enableProposed)`.
  @visibleForTesting
  static bool resolve({
    required bool approved,
    required bool isDebug,
    required bool useMock,
    required bool enableProposed,
  }) =>
      approved || (isDebug && useMock && enableProposed);

  static bool _effective(bool approved) => resolve(
        approved: approved,
        isDebug: kDebugMode,
        useMock: AppEnv.useMock,
        enableProposed: AppEnv.enableProposed,
      );

  // ── Per-endpoint approval constants (flip individually in one line) ────────

  // Sadhana (finalized in v0.4.0 — no longer x-proposed)
  static const bool sadhanaStatsApproved = true;
  static const bool sadhanaAuditHistoryApproved = true;

  // Seva v2 (finalized in v0.4.0 — no longer x-proposed)
  static const bool sevaWeekStatusApproved = true;
  static const bool sevaAvailabilityApproved = true;
  static const bool sevaDirectBookingApproved = true;
  static const bool sevaWeeklyProgressApproved = true;
  static const bool sevaPeerReplacementApproved = true;

  // Users / Residence / Break (finalized in v0.4.0 — no longer x-proposed)
  static const bool userOnBreakApproved = true;
  static const bool residenceStatusRequestsApproved = true;

  // Counsellor (finalized in v0.4.0; pending summary still says [PROPOSED])
  static const bool counsellorChangePendingAndWithdrawApproved = true;

  // Registration (summary still says [PROPOSED - PENDING APPROVAL])
  static const bool preacherOnboardingApproved = true;
  static const bool registrationHistoryApproved = true;

  // Preacher v0.4.0 optional/proposed controls (flags only in Module 9)
  static const bool preacherDevoteeDrillDownApproved = true;
  static const bool preacherGroupPromotionApproved = true;
  static const bool preacherResidenceStatusQueueApproved = true;

  // IM v0.4.0 controls (appointments summary still says [PROPOSED])
  static const bool imDayTableApproved = true;
  static const bool imDevoteeLookupApproved = true;
  static const bool imCustomSevaApproved = true;
  static const bool imAppointmentsApproved = true;

  // Centre Transfer (summary still says [PROPOSED - PENDING APPROVAL])
  static const bool centreTransferApproved = true;

  // ── Effective runtime flags ────────────────────────────────────────────────

  // Sadhana
  static bool get sadhanaStats => _effective(sadhanaStatsApproved);
  static bool get sadhanaAuditHistory => _effective(sadhanaAuditHistoryApproved);

  // Seva v2
  static bool get sevaWeekStatus => _effective(sevaWeekStatusApproved);
  static bool get sevaAvailability => _effective(sevaAvailabilityApproved);
  static bool get sevaDirectBooking => _effective(sevaDirectBookingApproved);
  static bool get sevaWeeklyProgress => _effective(sevaWeeklyProgressApproved);
  static bool get sevaPeerReplacement => _effective(sevaPeerReplacementApproved);

  // Users / Residence / Break
  static bool get userOnBreak => _effective(userOnBreakApproved);
  static bool get residenceStatusRequests =>
      _effective(residenceStatusRequestsApproved);

  // Counsellor
  static bool get counsellorChangePendingAndWithdraw =>
      _effective(counsellorChangePendingAndWithdrawApproved);

  // Registration
  static bool get preacherOnboarding => _effective(preacherOnboardingApproved);
  static bool get registrationHistory => _effective(registrationHistoryApproved);

  // Preacher v0.4.0 optional/proposed controls
  static bool get preacherDevoteeDrillDown =>
      _effective(preacherDevoteeDrillDownApproved);
  static bool get preacherGroupPromotion =>
      _effective(preacherGroupPromotionApproved);
  static bool get preacherResidenceStatusQueue =>
      _effective(preacherResidenceStatusQueueApproved);

  // IM v0.4.0 controls
  static bool get imDayTable => _effective(imDayTableApproved);
  static bool get imDevoteeLookup => _effective(imDevoteeLookupApproved);
  static bool get imCustomSeva => _effective(imCustomSevaApproved);
  static bool get imAppointments => _effective(imAppointmentsApproved);

  // Centre Transfer
  static bool get centreTransfer => _effective(centreTransferApproved);
}
