import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadhna_tracker/core/router/app_router.dart';
import 'package:sadhna_tracker/core/router/app_routes.dart';
import 'package:sadhna_tracker/core/session/session_controller.dart';
import 'package:sadhna_tracker/core/session/session_models.dart';
import 'package:sadhna_tracker/features/auth/data/auth_repository.dart';
import 'package:sadhna_tracker/features/auth/data/mock_auth_repository.dart';
import 'package:sadhna_tracker/features/registration/data/mock_registration_repository.dart';
import 'package:sadhna_tracker/features/registration/data/registration_repository.dart';
import 'package:sadhna_tracker/features/registration/domain/registration_models.dart';
import 'package:sadhna_tracker/main.dart';

void main() {
  group('Registration route guards', () {
    SessionUser makeUser(AccountStatus status) => SessionUser(
          id: 'u1',
          uniqueId: 'GGD-00100',
          fullName: 'Applicant',
          role: UserRole.devotee,
          accountStatus: status,
          residenceStatus: ResidenceStatus.activeResident,
          centreName: 'GGD VOICE',
          groupName: 'Nakula',
        );

    test('allows REJECTED user onto /register for resubmission only', () {
      final rejected = AuthenticatedSession(makeUser(AccountStatus.rejected));
      final pending =
          AuthenticatedSession(makeUser(AccountStatus.pendingApproval));

      expect(
        computeAppRedirect(
          session: rejected,
          location: AppRoutes.registerPath,
        ),
        isNull,
      );
      expect(
        computeAppRedirect(
          session: pending,
          location: AppRoutes.registerPath,
        ),
        AppRoutes.accountStatusPath,
      );
    });
  });

  group('Devotee Registration end-to-end flow', () {
    testWidgets('completes 3-step registration on 320 dp phone', (tester) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(
            MockAuthRepository(simulatedDelay: Duration.zero),
          ),
          registrationRepositoryProvider.overrideWithValue(
            MockRegistrationRepository(simulatedDelay: Duration.zero),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const SadhnaTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Open registration from login screen.
      final registerLink = find.text('Register as Devotee');
      await tester.ensureVisible(registerLink);
      await tester.tap(registerLink);
      await tester.pumpAndSettle();

      expect(find.text('Step 1 of 3'), findsOneWidget);

      // Step 1: Request & verify OTP.
      await tester.enterText(find.byType(TextFormField), '9876543210');
      await tester.tap(find.text('Send Verification OTP'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField), '123456');
      final verifyBtn = find.text('Verify & Continue');
      await tester.ensureVisible(verifyBtn);
      await tester.tap(verifyBtn);
      await tester.pumpAndSettle();

      // Step 2: Personal details.
      expect(find.text('Step 2 of 3'), findsOneWidget);
      await tester.enterText(
        find.byType(TextFormField).first,
        'Gauranga Das',
      );
      final continueBtn = find.text('Continue');
      await tester.ensureVisible(continueBtn);
      await tester.tap(continueBtn);
      await tester.pumpAndSettle();

      // Step 3: Community details.
      expect(find.text('Step 3 of 3'), findsOneWidget);
      await tester.tap(find.byType(DropdownButtonFormField<String>).at(0));
      await tester.pumpAndSettle();
      await tester.tap(find.text('GGD VOICE').last);
      await tester.pumpAndSettle();

      await tester.tap(find.byType(DropdownButtonFormField<String>).at(1));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nakula').last);
      await tester.pumpAndSettle();

      await tester.tap(find.byType(DropdownButtonFormField<String>).at(2));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sanket Pr (Narhe Youth Center)').last);
      await tester.pumpAndSettle();

      final submitBtn = find.text('Submit Registration');
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      // Redirected to Account Status screen as PENDING_APPROVAL.
      final session = container.read(sessionControllerProvider);
      expect(session, isA<AuthenticatedSession>());
      expect(
        (session as AuthenticatedSession).user.accountStatus,
        AccountStatus.pendingApproval,
      );
      expect(find.text('Awaiting Preacher Approval'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('rejected applicant can edit and resubmit', (tester) async {
      final container = ProviderContainer(
        overrides: [
          registrationRepositoryProvider.overrideWithValue(
            MockRegistrationRepository(
              simulatedDelay: Duration.zero,
              initialStatus: RegistrationStatusRecord(
                id: 'reg-1',
                status: RegistrationWorkflowStatus.rejected,
                rejectionReason: 'Please pick the right centre.',
                submittedAt: DateTime.utc(2026, 12, 19, 10, 0),
              ),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.read(sessionControllerProvider.notifier).useMockRejected();

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const SadhnaTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Registration Needs Updates'), findsOneWidget);
      await tester.tap(find.text('Edit & Resubmit'));
      await tester.pumpAndSettle();

      // Resubmit starts at Step 1 of 2 (personal details, pre-filled).
      expect(find.text('Step 1 of 2'), findsOneWidget);
      final continueBtn = find.text('Continue');
      await tester.ensureVisible(continueBtn);
      await tester.tap(continueBtn);
      await tester.pumpAndSettle();

      expect(find.text('Step 2 of 2'), findsOneWidget);
      final resubmitBtn = find.text('Resubmit Registration');
      await tester.ensureVisible(resubmitBtn);
      await tester.tap(resubmitBtn);
      await tester.pumpAndSettle();

      expect(find.text('Awaiting Preacher Approval'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
