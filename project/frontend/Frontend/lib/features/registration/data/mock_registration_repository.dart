import '../../../core/network/app_failure.dart';
import '../../../core/network/problem_detail.dart';
import '../../../core/session/session_models.dart';
import '../domain/registration_models.dart';
import 'registration_dtos.dart';
import 'registration_repository.dart';

/// Deterministic mock implementation of [RegistrationRepository].
///
/// Uses the centres and four Sadhana groups documented in SRS v0.4 and the
/// consolidated business logic reference.
class MockRegistrationRepository implements RegistrationRepository {
  MockRegistrationRepository({
    this.simulatedDelay = const Duration(milliseconds: 500),
    DateTime Function()? clock,
    this.simulateOfflineOnOptions = false,
    RegistrationStatusRecord? initialStatus,
  })  : _clock = clock ?? DateTime.now,
        _currentStatus = initialStatus;

  final Duration simulatedDelay;
  final DateTime Function() _clock;
  final bool simulateOfflineOnOptions;

  RegistrationStatusRecord? _currentStatus;
  RegistrationDraft _draft = const RegistrationDraft(
    fullName: 'Mock Rejected Applicant',
    email: 'applicant@example.com',
    centreId: '10000000-0000-4000-8000-000000000001',
    groupId: '20000000-0000-4000-8000-000000000001',
    counsellorId: '30000000-0000-4000-8000-000000000001',
    residenceStatus: ResidenceStatus.activeResident,
  );

  static const RegistrationOptions mockOptions = RegistrationOptions(
    centres: <CentreOption>[
      CentreOption(
        id: '10000000-0000-4000-8000-000000000001',
        name: 'GGD VOICE',
      ),
      CentreOption(
        id: '10000000-0000-4000-8000-000000000002',
        name: 'Narhe Youth Center',
      ),
    ],
    groups: <GroupOption>[
      GroupOption(
        id: '20000000-0000-4000-8000-000000000001',
        name: 'Nakula',
      ),
      GroupOption(
        id: '20000000-0000-4000-8000-000000000002',
        name: 'Arjuna',
      ),
      GroupOption(
        id: '20000000-0000-4000-8000-000000000003',
        name: 'Bhima',
      ),
      GroupOption(
        id: '20000000-0000-4000-8000-000000000004',
        name: 'Yudhishtir',
      ),
    ],
    counsellors: <CounsellorOption>[
      CounsellorOption(
        id: '30000000-0000-4000-8000-000000000001',
        name: 'Abhijit Pr',
        centreId: '10000000-0000-4000-8000-000000000001',
        centreName: 'GGD VOICE',
      ),
      CounsellorOption(
        id: '30000000-0000-4000-8000-000000000002',
        name: 'Ravi Pr',
        centreId: '10000000-0000-4000-8000-000000000001',
        centreName: 'GGD VOICE',
      ),
      CounsellorOption(
        id: '30000000-0000-4000-8000-000000000003',
        name: 'Sanket Pr',
        centreId: '10000000-0000-4000-8000-000000000002',
        centreName: 'Narhe Youth Center',
      ),
    ],
    residenceStatuses: <ResidenceStatus>[
      ResidenceStatus.activeResident,
      ResidenceStatus.nonResident,
      ResidenceStatus.temporarilyInactive,
    ],
  );

  Future<void> _delay() async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }
  }

  @override
  Future<RegistrationResult<RegistrationOptions>> fetchOptions() async {
    await _delay();
    if (simulateOfflineOnOptions) {
      return const RegistrationError<RegistrationOptions>(NetworkFailure());
    }
    return const RegistrationSuccess<RegistrationOptions>(mockOptions);
  }

  @override
  Future<RegistrationResult<RegistrationStatusRecord>> submitDevotee(
    DevoteeRegistrationRequestDto request,
  ) async {
    await _delay();

    if (request.fullName.trim().length < 2) {
      return RegistrationError<RegistrationStatusRecord>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Validation Failed',
            status: 400,
            detail: 'Please check the highlighted registration fields.',
            instance: '/api/v1/registrations/devotees',
            code: 'VALIDATION_ERROR',
            errors: <FieldError>[
              FieldError(
                field: 'fullName',
                message: 'Full name must be at least 2 characters.',
              ),
            ],
          ),
        ),
      );
    }

    _draft = RegistrationDraft(
      fullName: request.fullName.trim(),
      email: request.email?.trim() ?? '',
      centreId: request.centreId,
      groupId: request.groupId,
      counsellorId: request.counsellorId,
      residenceStatus: request.residenceStatus,
      profilePhotoUrl: request.profilePhotoUrl,
    );

    final record = RegistrationStatusRecord(
      id: '40000000-0000-4000-8000-000000000001',
      status: RegistrationWorkflowStatus.pending,
      submittedAt: _clock().toUtc(),
    );
    _currentStatus = record;
    return RegistrationSuccess<RegistrationStatusRecord>(record);
  }

  @override
  Future<RegistrationResult<RegistrationStatusRecord>> fetchMyStatus() async {
    await _delay();
    final record = _currentStatus ??
        RegistrationStatusRecord(
          id: '40000000-0000-4000-8000-000000000001',
          status: RegistrationWorkflowStatus.pending,
          submittedAt: _clock().toUtc().subtract(const Duration(hours: 2)),
        );
    return RegistrationSuccess<RegistrationStatusRecord>(record);
  }

  @override
  Future<RegistrationResult<RegistrationStatusRecord>> resubmit(
    DevoteeRegistrationResubmitRequestDto request,
  ) async {
    await _delay();

    _draft = RegistrationDraft(
      fullName: request.fullName.trim(),
      email: request.email?.trim() ?? '',
      centreId: request.centreId,
      groupId: request.groupId,
      counsellorId: request.counsellorId,
      residenceStatus: request.residenceStatus,
      profilePhotoUrl: request.profilePhotoUrl,
    );

    final record = RegistrationStatusRecord(
      id: _currentStatus?.id ?? '40000000-0000-4000-8000-000000000001',
      status: RegistrationWorkflowStatus.pending,
      submittedAt: _clock().toUtc(),
    );
    _currentStatus = record;
    return RegistrationSuccess<RegistrationStatusRecord>(record);
  }

  @override
  RegistrationDraft getCurrentDraft() => _draft;
}
