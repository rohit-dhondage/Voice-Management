import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/app_failure.dart';
import '../../../core/session/session_controller.dart';
import '../../auth/domain/auth_models.dart';
import '../data/mock_profile_repository.dart';
import '../data/profile_dtos.dart';
import '../data/profile_repository.dart';
import '../domain/profile_models.dart';

enum ProfileSection {
  overview('Overview'),
  requests('Requests'),
  history('History');

  const ProfileSection(this.label);

  final String label;
}

class ProfileState {
  const ProfileState({
    this.section = ProfileSection.overview,
    this.profile,
    this.centres = const <ProfileCentreSummary>[],
    this.counsellors = const <ProfileCounsellorSummary>[],
    this.counsellorRequests = const <CounsellorChangeRequest>[],
    this.transferRequests = const <CentreTransferRequest>[],
    this.history = const <AuditHistoryItem>[],
    this.centreHistory = const <AuditHistoryItem>[],
    this.isLoading = true,
    this.isMutating = false,
    this.errorMessage,
    this.isOffline = false,
  });

  final ProfileSection section;
  final UserProfile? profile;
  final List<ProfileCentreSummary> centres;
  final List<ProfileCounsellorSummary> counsellors;
  final List<CounsellorChangeRequest> counsellorRequests;
  final List<CentreTransferRequest> transferRequests;
  final List<AuditHistoryItem> history;
  final List<AuditHistoryItem> centreHistory;
  final bool isLoading;
  final bool isMutating;
  final String? errorMessage;
  final bool isOffline;

  String centreNameById(String id) {
    for (final c in centres) {
      if (c.id == id) return c.name;
    }
    return 'Centre';
  }

  String counsellorNameById(String id) {
    for (final c in counsellors) {
      if (c.id == id) return c.name;
    }
    return 'Counsellor';
  }

  ProfileState copyWith({
    ProfileSection? section,
    UserProfile? profile,
    List<ProfileCentreSummary>? centres,
    List<ProfileCounsellorSummary>? counsellors,
    List<CounsellorChangeRequest>? counsellorRequests,
    List<CentreTransferRequest>? transferRequests,
    List<AuditHistoryItem>? history,
    List<AuditHistoryItem>? centreHistory,
    bool? isLoading,
    bool? isMutating,
    String? errorMessage,
    bool clearError = false,
    bool? isOffline,
  }) {
    return ProfileState(
      section: section ?? this.section,
      profile: profile ?? this.profile,
      centres: centres ?? this.centres,
      counsellors: counsellors ?? this.counsellors,
      counsellorRequests: counsellorRequests ?? this.counsellorRequests,
      transferRequests: transferRequests ?? this.transferRequests,
      history: history ?? this.history,
      centreHistory: centreHistory ?? this.centreHistory,
      isLoading: isLoading ?? this.isLoading,
      isMutating: isMutating ?? this.isMutating,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isOffline: isOffline ?? this.isOffline,
    );
  }
}

class ProfileController extends Notifier<ProfileState> {
  @override
  ProfileState build() {
    final user = ref.watch(currentUserProvider);
    final repo = ref.read(profileRepositoryProvider);
    if (user != null && repo is MockProfileRepository) {
      repo.syncFromSessionUser(user);
    }
    Future<void>.microtask(loadAll);
    return const ProfileState();
  }

  ProfileRepository get _repo => ref.read(profileRepositoryProvider);

  void selectSection(ProfileSection section) {
    if (state.section == section) return;
    state = state.copyWith(section: section);
  }

  Future<void> loadAll() async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      isOffline: false,
    );

    final results = await Future.wait<Object>([
      _repo.fetchMyProfile(),
      _repo.fetchCentres(),
      _repo.fetchAvailableCounsellors(),
      _repo.fetchMyCounsellorChangeRequests(),
      _repo.fetchMyCentreTransferRequests(),
      _repo.fetchMyHistory(),
      _repo.fetchMyCentreHistory(),
    ]);

    final profileRes = results[0] as ProfileResult<UserProfile>;
    final centresRes = results[1] as ProfileResult<List<ProfileCentreSummary>>;
    final counsellorsRes =
        results[2] as ProfileResult<List<ProfileCounsellorSummary>>;
    final cChangeRes =
        results[3] as ProfileResult<List<CounsellorChangeRequest>>;
    final transferRes =
        results[4] as ProfileResult<List<CentreTransferRequest>>;
    final historyRes = results[5] as ProfileResult<List<AuditHistoryItem>>;
    final centreHistRes = results[6] as ProfileResult<List<AuditHistoryItem>>;

    AppFailure? firstFailure;
    for (final res in <ProfileResult<dynamic>>[
      profileRes,
      centresRes,
      counsellorsRes,
      cChangeRes,
      transferRes,
      historyRes,
      centreHistRes,
    ]) {
      if (res is ProfileError<dynamic>) {
        firstFailure = res.failure;
        break;
      }
    }

    state = state.copyWith(
      profile: switch (profileRes) {
        ProfileSuccess(:final value) => value,
        ProfileError() => state.profile,
      },
      centres: switch (centresRes) {
        ProfileSuccess(:final value) => value,
        ProfileError() => state.centres,
      },
      counsellors: switch (counsellorsRes) {
        ProfileSuccess(:final value) => value,
        ProfileError() => state.counsellors,
      },
      counsellorRequests: switch (cChangeRes) {
        ProfileSuccess(:final value) => value,
        ProfileError() => state.counsellorRequests,
      },
      transferRequests: switch (transferRes) {
        ProfileSuccess(:final value) => value,
        ProfileError() => state.transferRequests,
      },
      history: switch (historyRes) {
        ProfileSuccess(:final value) => value,
        ProfileError() => state.history,
      },
      centreHistory: switch (centreHistRes) {
        ProfileSuccess(:final value) => value,
        ProfileError() => state.centreHistory,
      },
      isLoading: false,
      errorMessage: firstFailure?.message,
      isOffline: firstFailure?.isOffline ?? false,
    );
  }

  Future<void> refresh() => loadAll();

  Future<ProfileResult<UserProfile>> updateProfile(
    UpdateUserProfileRequestDto request,
  ) async {
    state = state.copyWith(isMutating: true);
    final result = await _repo.updateMyProfile(request);
    if (result is ProfileSuccess<UserProfile>) {
      final histRes = await _repo.fetchMyHistory();
      state = state.copyWith(
        profile: result.value,
        history: switch (histRes) {
          ProfileSuccess(:final value) => value,
          ProfileError() => state.history,
        },
        isMutating: false,
      );
      ref
          .read(sessionControllerProvider.notifier)
          .updateDisplayName(result.value.fullName);
    } else {
      state = state.copyWith(isMutating: false);
    }
    return result;
  }

  Future<ProfileResult<OtpRequestResult>> requestMobileChange(
    MobileChangeRequestDto request,
  ) async {
    state = state.copyWith(isMutating: true);
    final result = await _repo.requestMobileChange(request);
    state = state.copyWith(isMutating: false);
    return result;
  }

  Future<ProfileResult<UserProfile>> verifyMobileChange(
    MobileChangeVerifyRequestDto request,
  ) async {
    state = state.copyWith(isMutating: true);
    final result = await _repo.verifyMobileChange(request);
    if (result is ProfileSuccess<UserProfile>) {
      final histRes = await _repo.fetchMyHistory();
      state = state.copyWith(
        profile: result.value,
        history: switch (histRes) {
          ProfileSuccess(:final value) => value,
          ProfileError() => state.history,
        },
        isMutating: false,
      );
    } else {
      state = state.copyWith(isMutating: false);
    }
    return result;
  }

  Future<ProfileResult<CounsellorChangeRequest>> requestCounsellorChange(
    CounsellorChangeRequestCreateDto request,
  ) async {
    state = state.copyWith(isMutating: true);
    final result = await _repo.createCounsellorChangeRequest(request);
    if (result is ProfileSuccess<CounsellorChangeRequest>) {
      final listRes = await _repo.fetchMyCounsellorChangeRequests();
      state = state.copyWith(
        counsellorRequests: switch (listRes) {
          ProfileSuccess(:final value) => value,
          ProfileError() => state.counsellorRequests,
        },
        isMutating: false,
      );
    } else {
      state = state.copyWith(isMutating: false);
    }
    return result;
  }

  Future<ProfileResult<bool>> updateNotificationSettings(
    bool dailySadhanaReminderEnabled,
  ) async {
    state = state.copyWith(isMutating: true);
    final result = await _repo.updateNotificationSettings(
      dailySadhanaReminderEnabled: dailySadhanaReminderEnabled,
    );
    if (result is ProfileSuccess<bool> && state.profile != null) {
      state = state.copyWith(
        profile: state.profile!.copyWith(
          dailySadhanaReminderEnabled: result.value,
        ),
        isMutating: false,
      );
    } else {
      state = state.copyWith(isMutating: false);
    }
    return result;
  }

  Future<ProfileResult<CentreTransferRequest>> requestCentreTransfer(
    CentreTransferRequestCreateDto request,
  ) async {
    state = state.copyWith(isMutating: true);
    final result = await _repo.createCentreTransferRequest(request);
    if (result is ProfileSuccess<CentreTransferRequest>) {
      final listRes = await _repo.fetchMyCentreTransferRequests();
      state = state.copyWith(
        transferRequests: switch (listRes) {
          ProfileSuccess(:final value) => value,
          ProfileError() => state.transferRequests,
        },
        isMutating: false,
      );
    } else {
      state = state.copyWith(isMutating: false);
    }
    return result;
  }
}

final profileControllerProvider =
    NotifierProvider<ProfileController, ProfileState>(
  ProfileController.new,
);
