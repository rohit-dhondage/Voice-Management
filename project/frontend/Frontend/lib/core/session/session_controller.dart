import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/token_storage.dart';
import 'session_models.dart';

/// Holds the current authentication/session state.
///
/// Defaults to [UnauthenticatedSession] so the app opens on the real Mobile
/// OTP Login screen (Task 3). Mock role switchers remain available for
/// quick emulator verification of Preacher/IM shells.
class SessionController extends Notifier<AuthSessionState> {
  @override
  AuthSessionState build() => const UnauthenticatedSession();

  void completeSignIn({
    required SessionUser user,
    required String accessToken,
    required String refreshToken,
  }) {
    unawaited(
      ref.read(tokenStorageProvider).saveTokens(
            accessToken: accessToken,
            refreshToken: refreshToken,
          ),
    );
    state = AuthenticatedSession(
      user,
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
  }

  void signOut() {
    unawaited(ref.read(tokenStorageProvider).clearTokens());
    state = const UnauthenticatedSession();
  }

  void updateDisplayName(String fullName) {
    final current = state;
    if (current is! AuthenticatedSession) return;
    final user = current.user;
    state = AuthenticatedSession(
      SessionUser(
        id: user.id,
        uniqueId: user.uniqueId,
        fullName: fullName,
        role: user.role,
        accountStatus: user.accountStatus,
        residenceStatus: user.residenceStatus,
        centreName: user.centreName,
        groupName: user.groupName,
        isIm: user.isIm,
        onBreak: user.onBreak,
        dailySadhanaReminderEnabled: user.dailySadhanaReminderEnabled,
        rejectionReason: user.rejectionReason,
      ),
      accessToken: current.accessToken,
      refreshToken: current.refreshToken,
    );
  }

  void useMockDevotee() => state = const AuthenticatedSession(_mockDevotee);

  void useMockPreacher() => state = const AuthenticatedSession(_mockPreacher);

  void useMockIm() => state = const AuthenticatedSession(_mockIm);

  void useMockPending() => state = const AuthenticatedSession(_mockPending);

  void useMockRejected() => state = const AuthenticatedSession(_mockRejected);

  static const SessionUser _mockDevotee = SessionUser(
    id: '00000000-0000-4000-8000-000000000001',
    uniqueId: 'GGD-00012',
    fullName: 'Mock Devotee',
    role: UserRole.devotee,
    accountStatus: AccountStatus.active,
    residenceStatus: ResidenceStatus.activeResident,
    centreName: 'GGD VOICE',
    groupName: 'Arjuna',
  );

  static const SessionUser _mockPreacher = SessionUser(
    id: '00000000-0000-4000-8000-000000000002',
    uniqueId: 'GGD-00003',
    fullName: 'Mock Preacher',
    role: UserRole.preacher,
    accountStatus: AccountStatus.active,
    residenceStatus: ResidenceStatus.activeResident,
    centreName: 'GGD VOICE',
    groupName: 'Yudhishtir',
  );

  static const SessionUser _mockIm = SessionUser(
    id: '00000000-0000-4000-8000-000000000003',
    uniqueId: 'GGD-00007',
    fullName: 'Mock IM',
    role: UserRole.devotee,
    isIm: true,
    accountStatus: AccountStatus.active,
    residenceStatus: ResidenceStatus.activeResident,
    centreName: 'GGD VOICE',
    groupName: 'Bhima',
  );

  static const SessionUser _mockPending = SessionUser(
    id: '00000000-0000-4000-8000-000000000004',
    uniqueId: 'GGD-00099',
    fullName: 'Mock Applicant',
    role: UserRole.devotee,
    accountStatus: AccountStatus.pendingApproval,
    residenceStatus: ResidenceStatus.activeResident,
    centreName: 'GGD VOICE',
    groupName: 'Nakula',
  );

  static const SessionUser _mockRejected = SessionUser(
    id: '00000000-0000-4000-8000-000000000005',
    uniqueId: 'GGD-00100',
    fullName: 'Mock Rejected Applicant',
    role: UserRole.devotee,
    accountStatus: AccountStatus.rejected,
    residenceStatus: ResidenceStatus.activeResident,
    centreName: 'GGD VOICE',
    groupName: 'Nakula',
    rejectionReason: 'Please verify your selected counsellor and centre.',
  );
}

final sessionControllerProvider =
    NotifierProvider<SessionController, AuthSessionState>(
  SessionController.new,
);

/// Convenience provider returning the current [SessionUser] if signed in.
final currentUserProvider = Provider<SessionUser?>((ref) {
  final session = ref.watch(sessionControllerProvider);
  return switch (session) {
    AuthenticatedSession(:final user) => user,
    UnauthenticatedSession() => null,
  };
});

/// Live unread notification count powering the AppBar bell badge.
/// Automatically resets to `0` when signed out or inactive; updated by
/// `NotificationsController` once notifications are loaded or marked read.
class UnreadNotificationsCountController extends Notifier<int> {
  @override
  int build() {
    final user = ref.watch(currentUserProvider);
    if (user == null || !user.isActive) return 0;
    return 3;
  }

  void setCount(int count) {
    state = count < 0 ? 0 : count;
  }
}

final unreadNotificationsCountProvider =
    NotifierProvider<UnreadNotificationsCountController, int>(
  UnreadNotificationsCountController.new,
);
