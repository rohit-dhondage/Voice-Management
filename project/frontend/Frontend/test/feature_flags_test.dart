import 'package:flutter_test/flutter_test.dart';
import 'package:sadhna_tracker/core/config/feature_flags.dart';

void main() {
  group('FeatureFlags.resolve', () {
    test(
      'single approved constant works against real backend and release builds',
      () {
        expect(
          FeatureFlags.resolve(
            approved: true,
            isDebug: false,
            useMock: false,
            enableProposed: false,
          ),
          isTrue,
        );
        expect(
          FeatureFlags.resolve(
            approved: true,
            isDebug: true,
            useMock: false,
            enableProposed: false,
          ),
          isTrue,
        );
        expect(
          FeatureFlags.resolve(
            approved: true,
            isDebug: true,
            useMock: true,
            enableProposed: false,
          ),
          isTrue,
        );
      },
    );

    test(
      'unapproved constant turns on ONLY when debug + USE_MOCK + ENABLE_PROPOSED',
      () {
        // All three true -> enabled in mock debug mode
        expect(
          FeatureFlags.resolve(
            approved: false,
            isDebug: true,
            useMock: true,
            enableProposed: true,
          ),
          isTrue,
        );

        // Missing any one condition -> stays disabled
        expect(
          FeatureFlags.resolve(
            approved: false,
            isDebug: false,
            useMock: true,
            enableProposed: true,
          ),
          isFalse,
        );
        expect(
          FeatureFlags.resolve(
            approved: false,
            isDebug: true,
            useMock: false,
            enableProposed: true,
          ),
          isFalse,
        );
        expect(
          FeatureFlags.resolve(
            approved: false,
            isDebug: true,
            useMock: true,
            enableProposed: false,
          ),
          isFalse,
        );
        expect(
          FeatureFlags.resolve(
            approved: false,
            isDebug: false,
            useMock: false,
            enableProposed: false,
          ),
          isFalse,
        );
      },
    );

    test('all effective getters match their named approved constants', () {
      expect(FeatureFlags.proposedOverrideActive, isFalse);
      expect(
        FeatureFlags.sadhanaStats,
        FeatureFlags.sadhanaStatsApproved,
      );
      expect(
        FeatureFlags.sadhanaAuditHistory,
        FeatureFlags.sadhanaAuditHistoryApproved,
      );
      expect(
        FeatureFlags.sevaWeekStatus,
        FeatureFlags.sevaWeekStatusApproved,
      );
      expect(
        FeatureFlags.sevaAvailability,
        FeatureFlags.sevaAvailabilityApproved,
      );
      expect(
        FeatureFlags.sevaDirectBooking,
        FeatureFlags.sevaDirectBookingApproved,
      );
      expect(
        FeatureFlags.sevaWeeklyProgress,
        FeatureFlags.sevaWeeklyProgressApproved,
      );
      expect(
        FeatureFlags.sevaPeerReplacement,
        FeatureFlags.sevaPeerReplacementApproved,
      );
      expect(
        FeatureFlags.userOnBreak,
        FeatureFlags.userOnBreakApproved,
      );
      expect(
        FeatureFlags.residenceStatusRequests,
        FeatureFlags.residenceStatusRequestsApproved,
      );
      expect(
        FeatureFlags.counsellorChangePendingAndWithdraw,
        FeatureFlags.counsellorChangePendingAndWithdrawApproved,
      );
      expect(
        FeatureFlags.preacherOnboarding,
        FeatureFlags.preacherOnboardingApproved,
      );
      expect(
        FeatureFlags.registrationHistory,
        FeatureFlags.registrationHistoryApproved,
      );
      expect(
        FeatureFlags.preacherDevoteeDrillDown,
        FeatureFlags.preacherDevoteeDrillDownApproved,
      );
      expect(
        FeatureFlags.preacherGroupPromotion,
        FeatureFlags.preacherGroupPromotionApproved,
      );
      expect(
        FeatureFlags.preacherResidenceStatusQueue,
        FeatureFlags.preacherResidenceStatusQueueApproved,
      );
      expect(
        FeatureFlags.imDayTable,
        FeatureFlags.imDayTableApproved,
      );
      expect(
        FeatureFlags.imDevoteeLookup,
        FeatureFlags.imDevoteeLookupApproved,
      );
      expect(
        FeatureFlags.imCustomSeva,
        FeatureFlags.imCustomSevaApproved,
      );
      expect(
        FeatureFlags.imAppointments,
        FeatureFlags.imAppointmentsApproved,
      );
      expect(
        FeatureFlags.centreTransfer,
        FeatureFlags.centreTransferApproved,
      );
    });
  });
}
