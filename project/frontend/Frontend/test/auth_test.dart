import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadhna_tracker/core/session/session_controller.dart';
import 'package:sadhna_tracker/core/session/session_models.dart';
import 'package:sadhna_tracker/features/auth/data/auth_dtos.dart';
import 'package:sadhna_tracker/features/auth/data/auth_repository.dart';
import 'package:sadhna_tracker/features/auth/data/mock_auth_repository.dart';
import 'package:sadhna_tracker/features/auth/domain/auth_models.dart';
import 'package:sadhna_tracker/main.dart';

void main() {
  group('MockAuthRepository rules', () {
    test('enforces 5 min expiry, 45s cooldown, unlimited retries, and logout',
        () async {
      var fakeNow = DateTime.utc(2026, 12, 20, 8, 0, 0);
      final repo = MockAuthRepository(
        simulatedDelay: Duration.zero,
        clock: () => fakeNow,
      );

      final otpReq = await repo.requestOtp(
        const OtpRequestDto(
          mobileNumber: '+919876543210',
          purpose: OtpPurpose.login,
        ),
      );
      expect(otpReq, isA<AuthSuccess<OtpRequestResult>>());
      final otpData = (otpReq as AuthSuccess<OtpRequestResult>).value;
      expect(otpData.resendAfterSeconds, 45);
      expect(
        otpData.expiresAt.difference(fakeNow),
        const Duration(minutes: 5),
      );

      // Unlimited wrong OTP attempts — never locks out.
      for (var i = 0; i < 6; i++) {
        final bad = await repo.verifyOtp(
          const OtpVerifyRequestDto(
            mobileNumber: '+919876543210',
            otp: '000000',
            purpose: OtpPurpose.login,
          ),
        );
        expect(bad, isA<AuthError<OtpVerifyResult>>());
      }

      // Valid OTP still succeeds on attempt 7 before expiry.
      final good = await repo.verifyOtp(
        const OtpVerifyRequestDto(
          mobileNumber: '+919876543210',
          otp: '123456',
          purpose: OtpPurpose.login,
        ),
      );
      expect(good, isA<AuthSuccess<OtpVerifyResult>>());

      final login = await repo.login(
        LoginRequestDto(
          mobileNumber: '+919876543210',
          verificationToken:
              (good as AuthSuccess<OtpVerifyResult>).value.verificationToken,
        ),
      );
      final tokens = (login as AuthSuccess<AuthTokens>).value;

      // Refresh works before logout.
      final refreshBeforeLogout = await repo.refresh(
        RefreshTokenRequestDto(refreshToken: tokens.refreshToken),
      );
      expect(refreshBeforeLogout, isA<AuthSuccess<AuthTokens>>());

      // Logout invalidates refresh token permanently.
      await repo.logout(LogoutRequestDto(refreshToken: tokens.refreshToken));
      final refreshAfterLogout = await repo.refresh(
        RefreshTokenRequestDto(refreshToken: tokens.refreshToken),
      );
      expect(refreshAfterLogout, isA<AuthError<AuthTokens>>());

      // Past 5 min expiry fails verification.
      fakeNow = fakeNow.add(const Duration(minutes: 6));
      final expired = await repo.verifyOtp(
        const OtpVerifyRequestDto(
          mobileNumber: '+919876543210',
          otp: '123456',
          purpose: OtpPurpose.login,
        ),
      );
      expect(expired, isA<AuthError<OtpVerifyResult>>());
    });
  });

  group('Mobile OTP LoginScreen end-to-end flow', () {
    testWidgets('validates mobile, retries wrong OTP, and signs in on 320 dp',
        (tester) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(
            MockAuthRepository(simulatedDelay: Duration.zero),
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

      // Opens on Login screen.
      expect(find.text('Step 1 of 2'), findsOneWidget);

      // Invalid short mobile shows inline validation error.
      await tester.tap(find.text('Send OTP'));
      await tester.pumpAndSettle();
      expect(find.text('Enter your 10-digit mobile number.'), findsOneWidget);

      // Enter Preacher mock number and request OTP.
      await tester.enterText(find.byType(TextFormField), '9876543211');
      await tester.tap(find.text('Send OTP'));
      await tester.pumpAndSettle();

      expect(find.text('Step 2 of 2'), findsOneWidget);
      expect(find.text('Resend OTP in 45s'), findsOneWidget);

      // Wrong OTP shows inline error without losing input.
      await tester.enterText(find.byType(TextFormField), '111111');
      final verifyButton = find.text('Verify & Sign In');
      await tester.ensureVisible(verifyButton);
      await tester.pumpAndSettle();
      await tester.tap(verifyButton);
      await tester.pumpAndSettle();
      expect(
        find.text('The 6-digit OTP is incorrect. Please check and retry.'),
        findsOneWidget,
      );

      // Correct OTP logs in and redirects to shell with Preacher tab.
      await tester.enterText(find.byType(TextFormField), '123456');
      await tester.ensureVisible(verifyButton);
      await tester.pumpAndSettle();
      await tester.tap(verifyButton);
      await tester.pumpAndSettle();

      final session = container.read(sessionControllerProvider);
      expect(session, isA<AuthenticatedSession>());
      expect((session as AuthenticatedSession).user.role, UserRole.preacher);
      expect(find.text('Preacher'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
