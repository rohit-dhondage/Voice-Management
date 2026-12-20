import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/registration_models.dart';
import 'mock_registration_repository.dart';
import 'registration_dtos.dart';

/// Repository contract matching the Devotee Registration module in
/// `openapi.yaml` (v0.2.0).
///
/// NOTE: Preacher self-registration (`POST /registrations/preachers`) is
/// intentionally NOT included yet because it is marked `x-proposed: true`
/// with `Option A` fields still `TODO`.
abstract interface class RegistrationRepository {
  /// `GET /registrations/options` (public)
  Future<RegistrationResult<RegistrationOptions>> fetchOptions();

  /// `POST /registrations/devotees` (public, requires OTP `verificationToken`)
  Future<RegistrationResult<RegistrationStatusRecord>> submitDevotee(
    DevoteeRegistrationRequestDto request,
  );

  /// `GET /registrations/me/status`
  ///
  /// TODO: Confirm pre-login verification mechanism vs JWT-authenticated
  /// access with the backend team before replacing the mock implementation.
  Future<RegistrationResult<RegistrationStatusRecord>> fetchMyStatus();

  /// `POST /registrations/me/resubmit`
  ///
  /// TODO: Confirm pre-login verification mechanism vs JWT-authenticated
  /// access with the backend team before replacing the mock implementation.
  Future<RegistrationResult<RegistrationStatusRecord>> resubmit(
    DevoteeRegistrationResubmitRequestDto request,
  );

  /// Returns the latest mock draft for pre-filling rejected resubmissions.
  /// Will be mapped from server profile/status data once backend finalises it.
  RegistrationDraft getCurrentDraft();
}

final registrationRepositoryProvider = Provider<RegistrationRepository>((ref) {
  return MockRegistrationRepository();
});
