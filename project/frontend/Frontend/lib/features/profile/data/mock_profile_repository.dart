import '../../../core/network/app_failure.dart';
import '../../../core/network/problem_detail.dart';
import '../../../core/session/session_models.dart';
import '../../auth/domain/auth_models.dart';
import '../domain/profile_models.dart';
import 'profile_dtos.dart';
import 'profile_repository.dart';

/// Deterministic mock implementing ONLY endpoints defined in `openapi.yaml` (v0.2.0).
class MockProfileRepository implements ProfileRepository {
  MockProfileRepository({
    this.simulatedDelay = const Duration(milliseconds: 300),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    _seed();
  }

  final Duration simulatedDelay;
  final DateTime Function() _clock;

  static const String mockOtp = '123456';
  static const int otpExpirySeconds = 300;
  static const int resendCooldownSeconds = 45;

  static const List<ProfileCentreSummary> _centres = <ProfileCentreSummary>[
    ProfileCentreSummary(id: 'centre-ggd', name: 'GGD VOICE'),
    ProfileCentreSummary(id: 'centre-nyc', name: 'Narhe Youth Center'),
    ProfileCentreSummary(id: 'centre-katraj', name: 'Katraj VOICE'),
  ];

  static const List<ProfileCounsellorSummary> _counsellors =
      <ProfileCounsellorSummary>[
    ProfileCounsellorSummary(
      id: 'preacher-1',
      name: 'HG Madhava Pr',
      centreId: 'centre-ggd',
      centreName: 'GGD VOICE',
    ),
    ProfileCounsellorSummary(
      id: 'preacher-2',
      name: 'HG Gauranga Das',
      centreId: 'centre-ggd',
      centreName: 'GGD VOICE',
    ),
    ProfileCounsellorSummary(
      id: 'preacher-3',
      name: 'HG Keshava Pr',
      centreId: 'centre-nyc',
      centreName: 'Narhe Youth Center',
    ),
    ProfileCounsellorSummary(
      id: 'preacher-4',
      name: 'HG Govinda Pr',
      centreId: 'centre-katraj',
      centreName: 'Katraj VOICE',
    ),
  ];

  late UserProfile _profile;
  final List<AuditHistoryItem> _history = <AuditHistoryItem>[];
  final List<AuditHistoryItem> _centreHistory = <AuditHistoryItem>[];
  final List<CounsellorChangeRequest> _counsellorRequests =
      <CounsellorChangeRequest>[];
  final List<CentreTransferRequest> _transferRequests =
      <CentreTransferRequest>[];
  DateTime? _lastOtpSentAt;
  DateTime? _otpExpiresAt;
  String? _pendingMobileChange;
  int _seq = 100;

  void _seed() {
    final now = _clock().toUtc();
    _profile = UserProfile(
      id: '00000000-0000-4000-8000-000000000001',
      uniqueId: 'GGD-00012',
      fullName: 'Mock Devotee',
      email: 'devotee@example.com',
      mobileNumber: '+919876543210',
      role: UserRole.devotee,
      centre: _centres[0],
      group: const ProfileGroupSummary(id: 'grp-arjuna', name: 'Arjuna'),
      counsellor: _counsellors[0],
      residenceStatus: ResidenceStatus.activeResident,
      accountStatus: AccountStatus.active,
      createdAt: now.subtract(const Duration(days: 180)),
    );

    _history.addAll(<AuditHistoryItem>[
      AuditHistoryItem(
        id: 'hist-1',
        action: 'GROUP_PROMOTED',
        actorId: 'preacher-1',
        actorName: 'HG Madhava Pr',
        previousValue: 'Nakula',
        newValue: 'Arjuna',
        reason: 'Consistent Sadhana over 8 weeks',
        timestamp: now.subtract(const Duration(days: 45)),
      ),
      AuditHistoryItem(
        id: 'hist-2',
        action: 'REGISTRATION_APPROVED',
        actorId: 'preacher-1',
        actorName: 'HG Madhava Pr',
        previousValue: 'PENDING_APPROVAL',
        newValue: 'ACTIVE',
        timestamp: now.subtract(const Duration(days: 179)),
      ),
    ]);

    _centreHistory.add(
      AuditHistoryItem(
        id: 'chist-1',
        action: 'CENTRE_JOINED',
        actorId: 'preacher-1',
        actorName: 'HG Madhava Pr',
        newValue: 'GGD VOICE (GGD-00012)',
        timestamp: now.subtract(const Duration(days: 179)),
      ),
    );
  }

  /// Aligns mock profile metadata when switching roles in dev mode.
  void syncFromSessionUser(SessionUser user) {
    _profile = UserProfile(
      id: user.id,
      uniqueId: user.uniqueId,
      fullName: user.fullName,
      email: _profile.email,
      mobileNumber: _profile.mobileNumber,
      role: user.role,
      isIm: user.isIm,
      onBreak: user.onBreak,
      dailySadhanaReminderEnabled: user.dailySadhanaReminderEnabled,
      centre: _centres
              .where((c) => c.name == user.centreName)
              .firstOrNull ??
          ProfileCentreSummary(id: 'centre-ggd', name: user.centreName),
      group: ProfileGroupSummary(
        id: 'grp-${user.groupName.toLowerCase()}',
        name: user.groupName,
      ),
      counsellor: _profile.counsellor,
      residenceStatus: user.residenceStatus,
      accountStatus: user.accountStatus,
      profilePhotoUrl: _profile.profilePhotoUrl,
      createdAt: _profile.createdAt,
    );
  }

  Future<void> _delay() async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }
  }

  @override
  Future<ProfileResult<UserProfile>> fetchMyProfile() async {
    await _delay();
    return ProfileSuccess<UserProfile>(_profile);
  }

  @override
  Future<ProfileResult<UserProfile>> updateMyProfile(
    UpdateUserProfileRequestDto request,
  ) async {
    await _delay();
    final nextName = request.fullName?.trim();
    if (nextName != null && (nextName.length < 2 || nextName.length > 100)) {
      return ProfileError<UserProfile>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Validation Failed',
            status: 400,
            detail: 'Please check the highlighted profile fields.',
            errors: <FieldError>[
              FieldError(
                field: 'fullName',
                message: 'Full name must be between 2 and 100 characters.',
              ),
            ],
          ),
        ),
      );
    }

    final nextEmail = request.email?.trim();
    if (nextEmail != null &&
        nextEmail.isNotEmpty &&
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(nextEmail)) {
      return ProfileError<UserProfile>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Validation Failed',
            status: 400,
            detail: 'Please check the highlighted profile fields.',
            errors: <FieldError>[
              FieldError(
                field: 'email',
                message: 'Enter a valid email address.',
              ),
            ],
          ),
        ),
      );
    }

    final prevName = _profile.fullName;
    _profile = _profile.copyWith(
      fullName: nextName != null && nextName.isNotEmpty ? nextName : null,
      email: nextEmail != null && nextEmail.isNotEmpty ? nextEmail : null,
      profilePhotoUrl: request.profilePhotoUrl,
      clearProfilePhotoUrl:
          request.profilePhotoUrl != null && request.profilePhotoUrl!.isEmpty,
    );

    if (prevName != _profile.fullName) {
      _history.insert(
        0,
        AuditHistoryItem(
          id: 'hist-${_seq++}',
          action: 'PROFILE_UPDATED',
          actorId: _profile.id,
          actorName: _profile.fullName,
          previousValue: prevName,
          newValue: _profile.fullName,
          timestamp: _clock().toUtc(),
        ),
      );
    }

    return ProfileSuccess<UserProfile>(_profile);
  }

  @override
  Future<ProfileResult<List<AuditHistoryItem>>> fetchMyHistory() async {
    await _delay();
    return ProfileSuccess<List<AuditHistoryItem>>(
      List<AuditHistoryItem>.unmodifiable(_history),
    );
  }

  @override
  Future<ProfileResult<OtpRequestResult>> requestMobileChange(
    MobileChangeRequestDto request,
  ) async {
    await _delay();
    final mobile = request.newMobileNumber.trim();
    if (!RegExp(r'^\+91[6-9]\d{9}$').hasMatch(mobile)) {
      return ProfileError<OtpRequestResult>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Validation Failed',
            status: 400,
            detail: 'Enter a valid 10-digit Indian mobile number.',
            errors: <FieldError>[
              FieldError(
                field: 'newMobileNumber',
                message: 'Enter a valid 10-digit Indian mobile number.',
              ),
            ],
          ),
        ),
      );
    }

    if (mobile == _profile.mobileNumber) {
      return ProfileError<OtpRequestResult>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Conflict',
            status: 409,
            detail: 'This is already your registered mobile number.',
            errors: <FieldError>[
              FieldError(
                field: 'newMobileNumber',
                message: 'Choose a different mobile number.',
              ),
            ],
          ),
        ),
      );
    }

    final now = _clock().toUtc();
    if (_lastOtpSentAt != null) {
      final elapsed = now.difference(_lastOtpSentAt!).inSeconds;
      if (elapsed < resendCooldownSeconds) {
        final wait = resendCooldownSeconds - elapsed;
        return ProfileError<OtpRequestResult>(
          AppFailure.fromProblemDetail(
            ProblemDetail(
              type: 'about:blank',
              title: 'Too Many Requests',
              status: 429,
              detail: 'Please wait $wait seconds before requesting another OTP.',
            ),
          ),
        );
      }
    }

    _lastOtpSentAt = now;
    _otpExpiresAt = now.add(const Duration(seconds: otpExpirySeconds));
    _pendingMobileChange = mobile;

    return ProfileSuccess<OtpRequestResult>(
      OtpRequestResult(
        expiresAt: _otpExpiresAt!,
        resendAfterSeconds: resendCooldownSeconds,
      ),
    );
  }

  @override
  Future<ProfileResult<UserProfile>> verifyMobileChange(
    MobileChangeVerifyRequestDto request,
  ) async {
    await _delay();
    final now = _clock().toUtc();
    if (_pendingMobileChange != request.newMobileNumber ||
        _otpExpiresAt == null ||
        now.isAfter(_otpExpiresAt!)) {
      return ProfileError<UserProfile>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Unauthorized',
            status: 401,
            detail: 'OTP has expired. Please request a new OTP.',
            errors: <FieldError>[
              FieldError(field: 'otp', message: 'OTP expired.'),
            ],
          ),
        ),
      );
    }

    if (request.otp.trim() != mockOtp) {
      return ProfileError<UserProfile>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Unauthorized',
            status: 401,
            detail: 'Invalid OTP. Please check and try again.',
            errors: <FieldError>[
              FieldError(
                field: 'otp',
                message: 'Incorrect 6-digit OTP (hint: 123456).',
              ),
            ],
          ),
        ),
      );
    }

    final previousMobile = _profile.mobileNumber;
    _profile = _profile.copyWith(mobileNumber: request.newMobileNumber.trim());
    _pendingMobileChange = null;
    _otpExpiresAt = null;
    _lastOtpSentAt = null;

    _history.insert(
      0,
      AuditHistoryItem(
        id: 'hist-${_seq++}',
        action: 'MOBILE_CHANGED',
        actorId: _profile.id,
        actorName: _profile.fullName,
        previousValue: previousMobile,
        newValue: _profile.mobileNumber,
        timestamp: now,
      ),
    );

    return ProfileSuccess<UserProfile>(_profile);
  }

  @override
  Future<ProfileResult<List<ProfileCounsellorSummary>>>
      fetchAvailableCounsellors({String? centreId}) async {
    await _delay();
    final list = centreId == null
        ? _counsellors
        : _counsellors.where((c) => c.centreId == centreId).toList();
    return ProfileSuccess<List<ProfileCounsellorSummary>>(list);
  }

  @override
  Future<ProfileResult<CounsellorChangeRequest>> createCounsellorChangeRequest(
    CounsellorChangeRequestCreateDto request,
  ) async {
    await _delay();
    if (request.requestedCounsellorId == _profile.counsellor?.id) {
      return ProfileError<CounsellorChangeRequest>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Validation Failed',
            status: 400,
            detail: 'Please select a different counsellor.',
            errors: <FieldError>[
              FieldError(
                field: 'requestedCounsellorId',
                message: 'Already assigned to this counsellor.',
              ),
            ],
          ),
        ),
      );
    }

    final hasPending = _counsellorRequests
        .any((r) => r.status == CounsellorChangeStatus.pending);
    if (hasPending) {
      return ProfileError<CounsellorChangeRequest>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Conflict',
            status: 409,
            detail:
                'You already have a pending counsellor-change request awaiting approval from your current counsellor.',
          ),
        ),
      );
    }

    final target = _counsellors
        .where((c) => c.id == request.requestedCounsellorId)
        .firstOrNull;
    final created = CounsellorChangeRequest(
      id: 'ccr-${_seq++}',
      devoteeId: _profile.id,
      currentCounsellorId: _profile.counsellor?.id ?? '',
      requestedCounsellorId: request.requestedCounsellorId,
      requestedCounsellorName: target?.name,
      status: CounsellorChangeStatus.pending,
      reason: request.reason,
      createdAt: _clock().toUtc(),
    );
    _counsellorRequests.insert(0, created);
    return ProfileSuccess<CounsellorChangeRequest>(created);
  }

  @override
  Future<ProfileResult<List<CounsellorChangeRequest>>>
      fetchMyCounsellorChangeRequests() async {
    await _delay();
    return ProfileSuccess<List<CounsellorChangeRequest>>(
      List<CounsellorChangeRequest>.unmodifiable(_counsellorRequests),
    );
  }

  @override
  Future<ProfileResult<List<ProfileCentreSummary>>> fetchCentres() async {
    await _delay();
    return const ProfileSuccess<List<ProfileCentreSummary>>(_centres);
  }

  @override
  Future<ProfileResult<CentreTransferRequest>> createCentreTransferRequest(
    CentreTransferRequestCreateDto request,
  ) async {
    await _delay();
    if (request.destinationCentreId == _profile.centre?.id) {
      return ProfileError<CentreTransferRequest>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Validation Failed',
            status: 400,
            detail: 'Select a destination centre different from your current centre.',
            errors: <FieldError>[
              FieldError(
                field: 'destinationCentreId',
                message: 'Already a member of this centre.',
              ),
            ],
          ),
        ),
      );
    }

    final hasPending = _transferRequests.any(
      (r) =>
          r.status == CentreTransferStatus.pendingCurrentCounsellor ||
          r.status == CentreTransferStatus.pendingDestinationPreacher,
    );
    if (hasPending) {
      return ProfileError<CentreTransferRequest>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Conflict',
            status: 409,
            detail: 'You already have a pending centre transfer request.',
          ),
        ),
      );
    }

    final created = CentreTransferRequest(
      id: 'ctr-${_seq++}',
      userId: _profile.id,
      sourceCentreId: _profile.centre?.id ?? '',
      destinationCentreId: request.destinationCentreId,
      status: CentreTransferStatus.pendingCurrentCounsellor,
      reason: request.reason,
      createdAt: _clock().toUtc(),
    );
    _transferRequests.insert(0, created);
    return ProfileSuccess<CentreTransferRequest>(created);
  }

  @override
  Future<ProfileResult<bool>> updateNotificationSettings({
    required bool dailySadhanaReminderEnabled,
  }) async {
    await _delay();
    _profile = _profile.copyWith(
      dailySadhanaReminderEnabled: dailySadhanaReminderEnabled,
    );
    return ProfileSuccess<bool>(dailySadhanaReminderEnabled);
  }

  @override
  Future<ProfileResult<List<CentreTransferRequest>>>
      fetchMyCentreTransferRequests() async {
    await _delay();
    return ProfileSuccess<List<CentreTransferRequest>>(
      List<CentreTransferRequest>.unmodifiable(_transferRequests),
    );
  }

  @override
  Future<ProfileResult<List<AuditHistoryItem>>> fetchMyCentreHistory() async {
    await _delay();
    return ProfileSuccess<List<AuditHistoryItem>>(
      List<AuditHistoryItem>.unmodifiable(_centreHistory),
    );
  }

  @override
  Future<ProfileResult<void>> requestAccountDeletion() async {
    await _delay();
    return const ProfileSuccess<void>(null);
  }
}
