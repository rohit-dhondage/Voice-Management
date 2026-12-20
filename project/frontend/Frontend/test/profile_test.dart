import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadhna_tracker/core/network/app_failure.dart';
import 'package:sadhna_tracker/core/session/session_controller.dart';
import 'package:sadhna_tracker/core/theme/app_theme.dart';
import 'package:sadhna_tracker/features/profile/data/mock_profile_repository.dart';
import 'package:sadhna_tracker/features/profile/data/profile_dtos.dart';
import 'package:sadhna_tracker/features/profile/data/profile_repository.dart';
import 'package:sadhna_tracker/features/profile/domain/profile_models.dart';
import 'package:sadhna_tracker/features/profile/presentation/profile_screen.dart';

void main() {
  group('MockProfileRepository contract rules', () {
    late DateTime now;
    late MockProfileRepository repo;

    setUp(() {
      now = DateTime.utc(2026, 12, 20, 6, 0);
      repo = MockProfileRepository(
        simulatedDelay: Duration.zero,
        clock: () => now,
      );
    });

    test('updates editable profile fields and records audit history', () async {
      final badEmail = await repo.updateMyProfile(
        const UpdateUserProfileRequestDto(email: 'invalid-email'),
      );
      expect(badEmail, isA<ProfileError<UserProfile>>());
      expect(
        (badEmail as ProfileError<UserProfile>).failure.fieldErrors['email'],
        isNotEmpty,
      );

      final updated = await repo.updateMyProfile(
        const UpdateUserProfileRequestDto(
          fullName: 'Arjuna Das',
          email: 'arjuna@example.com',
        ),
      );
      expect(updated, isA<ProfileSuccess<UserProfile>>());
      expect((updated as ProfileSuccess<UserProfile>).value.fullName, 'Arjuna Das');

      final history = await repo.fetchMyHistory();
      expect(history, isA<ProfileSuccess<List<AuditHistoryItem>>>());
      expect(
        (history as ProfileSuccess<List<AuditHistoryItem>>).value.first.action,
        'PROFILE_UPDATED',
      );
    });

    test('mobile change enforces conflict, cooldown, retry, and updates profile',
        () async {
      final sameMobile = await repo.requestMobileChange(
        const MobileChangeRequestDto(newMobileNumber: '+919876543210'),
      );
      expect(sameMobile, isA<ProfileError<dynamic>>());
      expect((sameMobile as ProfileError<dynamic>).failure, isA<ConflictFailure>());

      final otpReq = await repo.requestMobileChange(
        const MobileChangeRequestDto(newMobileNumber: '+919876543299'),
      );
      expect(otpReq, isA<ProfileSuccess<dynamic>>());

      // Resend inside 45s cooldown -> 429
      final tooSoon = await repo.requestMobileChange(
        const MobileChangeRequestDto(newMobileNumber: '+919876543299'),
      );
      expect(tooSoon, isA<ProfileError<dynamic>>());
      expect((tooSoon as ProfileError<dynamic>).failure, isA<RateLimitFailure>());

      // Wrong OTP -> 401 with field error (unlimited retries)
      final wrongOtp = await repo.verifyMobileChange(
        const MobileChangeVerifyRequestDto(
          newMobileNumber: '+919876543299',
          otp: '000000',
        ),
      );
      expect(wrongOtp, isA<ProfileError<UserProfile>>());
      expect(
        (wrongOtp as ProfileError<UserProfile>).failure,
        isA<UnauthorizedFailure>(),
      );

      // Correct OTP succeeds
      final ok = await repo.verifyMobileChange(
        const MobileChangeVerifyRequestDto(
          newMobileNumber: '+919876543299',
          otp: MockProfileRepository.mockOtp,
        ),
      );
      expect(ok, isA<ProfileSuccess<UserProfile>>());
      expect(
        (ok as ProfileSuccess<UserProfile>).value.mobileNumber,
        '+919876543299',
      );
    });

    test('counsellor change blocks current counsellor and duplicate pending',
        () async {
      final same = await repo.createCounsellorChangeRequest(
        const CounsellorChangeRequestCreateDto(
          requestedCounsellorId: 'preacher-1',
        ),
      );
      expect(same, isA<ProfileError<CounsellorChangeRequest>>());
      expect(
        (same as ProfileError<CounsellorChangeRequest>).failure,
        isA<ValidationFailure>(),
      );

      final created = await repo.createCounsellorChangeRequest(
        const CounsellorChangeRequestCreateDto(
          requestedCounsellorId: 'preacher-3',
          reason: 'Relocated closer to NYC',
        ),
      );
      expect(created, isA<ProfileSuccess<CounsellorChangeRequest>>());
      expect(
        (created as ProfileSuccess<CounsellorChangeRequest>).value.status,
        CounsellorChangeStatus.pending,
      );

      final dup = await repo.createCounsellorChangeRequest(
        const CounsellorChangeRequestCreateDto(
          requestedCounsellorId: 'preacher-2',
        ),
      );
      expect(dup, isA<ProfileError<CounsellorChangeRequest>>());
      expect(
        (dup as ProfileError<CounsellorChangeRequest>).failure,
        isA<ConflictFailure>(),
      );
    });

    test('centre transfer enforces different centre and dual-approval status',
        () async {
      final same = await repo.createCentreTransferRequest(
        const CentreTransferRequestCreateDto(
          destinationCentreId: 'centre-ggd',
        ),
      );
      expect(same, isA<ProfileError<CentreTransferRequest>>());
      expect(
        (same as ProfileError<CentreTransferRequest>).failure,
        isA<ValidationFailure>(),
      );

      final created = await repo.createCentreTransferRequest(
        const CentreTransferRequestCreateDto(
          destinationCentreId: 'centre-nyc',
          reason: 'Job transfer',
        ),
      );
      expect(created, isA<ProfileSuccess<CentreTransferRequest>>());
      expect(
        (created as ProfileSuccess<CentreTransferRequest>).value.status,
        CentreTransferStatus.pendingCurrentCounsellor,
      );

      final dup = await repo.createCentreTransferRequest(
        const CentreTransferRequestCreateDto(
          destinationCentreId: 'centre-katraj',
        ),
      );
      expect(dup, isA<ProfileError<CentreTransferRequest>>());
      expect(
        (dup as ProfileError<CentreTransferRequest>).failure,
        isA<ConflictFailure>(),
      );
    });
  });

  group('ProfileScreen widget checks', () {
    testWidgets(
      'renders Overview, Requests, History on 320 dp @ 2.0x text scale',
      (tester) async {
        tester.view.physicalSize = const Size(320, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final container = ProviderContainer(
          overrides: [
            profileRepositoryProvider.overrideWithValue(
              MockProfileRepository(simulatedDelay: Duration.zero),
            ),
          ],
        );
        addTearDown(container.dispose);
        container.read(sessionControllerProvider.notifier).useMockDevotee();

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.light,
              home: const MediaQuery(
                data: MediaQueryData(
                  size: Size(320, 740),
                  textScaler: TextScaler.linear(2.0),
                ),
                child: Scaffold(body: ProfileScreen()),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Member ID: GGD-00012'), findsOneWidget);
        expect(find.text('Residence Status (Read-Only)'), findsOneWidget);
        expect(find.text('Edit Profile'), findsOneWidget);

        await tester.tap(find.text('Requests'));
        await tester.pumpAndSettle();
        expect(find.text('Counsellor Change'), findsOneWidget);
        expect(find.text('Centre Transfer [Proposed]'), findsOneWidget);

        await tester.tap(find.text('History'));
        await tester.pumpAndSettle();
        expect(find.text('Account Audit History'), findsOneWidget);
        expect(find.text('Centre Membership History [Proposed]'), findsOneWidget);

        expect(tester.takeException(), isNull);
      },
    );
  });
}
