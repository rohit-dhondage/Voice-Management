import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadhna_tracker/core/network/app_failure.dart';
import 'package:sadhna_tracker/core/session/session_models.dart';
import 'package:sadhna_tracker/core/theme/app_theme.dart';
import 'package:sadhna_tracker/features/groups/data/group_repository.dart';
import 'package:sadhna_tracker/features/preacher/data/mock_preacher_repository.dart';
import 'package:sadhna_tracker/features/preacher/data/preacher_dtos.dart';
import 'package:sadhna_tracker/features/preacher/data/preacher_repository.dart';
import 'package:sadhna_tracker/features/preacher/domain/preacher_models.dart';
import 'package:sadhna_tracker/features/preacher/presentation/preacher_dashboard_screen.dart';
import 'package:sadhna_tracker/features/users/domain/user_models.dart';
import 'package:sadhna_tracker/shared/models/decision_request.dart';

void main() {
  group('MockPreacherRepository rules', () {
    late MockPreacherRepository repo;

    setUp(() {
      repo = MockPreacherRepository(simulatedDelay: Duration.zero);
    });

    test('enforces mandatory rejection reason on registration, onboarding, request',
        () async {
      final regBad = await repo.decideRegistration(
        'reg-1',
        const DecisionRequestDto(decision: DecisionAction.reject, reason: 'no'),
      );
      expect(regBad, isA<PreacherError<void>>());
      expect(
        (regBad as PreacherError<void>).failure,
        isA<ValidationFailure>(),
      );

      final regOk = await repo.decideRegistration(
        'reg-1',
        const DecisionRequestDto(
          decision: DecisionAction.reject,
          reason: 'Invalid centre selected',
        ),
      );
      expect(regOk, isA<PreacherSuccess<void>>());

      final onbBad = await repo.decideOnboarding(
        'onb-1',
        const DecisionRequestDto(decision: DecisionAction.reject, reason: ''),
      );
      expect(onbBad, isA<PreacherError<void>>());

      final reqBad = await repo.decideRequest(
        'prq-1',
        const DecisionRequestDto(decision: DecisionAction.reject, reason: 'x'),
      );
      expect(reqBad, isA<PreacherError<PreacherRequestItem>>());

      final reqOk = await repo.decideRequest(
        'prq-1',
        const DecisionRequestDto(decision: DecisionAction.approve),
      );
      expect(reqOk, isA<PreacherSuccess<PreacherRequestItem>>());
    });

    test('filters /devotees, /counselees, and /centre-residents by groupId & search', () async {
      final byGroup = await repo.fetchMonitoredDevotees(groupId: 'grp-arjuna');
      final gList = (byGroup as PreacherSuccess<List<MonitoredDevoteeItem>>).value;
      expect(gList.length, 1);
      expect(gList.single.fullName, 'Arjuna Das');
      expect(gList.single.relationship, DevoteeRelationship.both);

      final bySearch = await repo.fetchCounselees(search: 'NYC-00004');
      final sList = (bySearch as PreacherSuccess<List<DevoteeSummary>>).value;
      expect(sList.single.fullName, 'Govinda Das');

      final resByGroup = await repo.fetchCentreResidents(groupId: 'grp-yudhishtir');
      final rList = (resByGroup as PreacherSuccess<List<DevoteeSummary>>).value;
      expect(rList.single.fullName, 'Shravan Pr');
    });

    test('suspend requires reason, reactivate restores active, residence updates', () async {
      final badSuspend = await repo.suspendDevotee(
        'u-shared-1',
        const SuspendDevoteeRequestDto(reason: 'no'),
      );
      expect(badSuspend, isA<PreacherError<ApiUserProfile>>());
      expect(
        (badSuspend as PreacherError<ApiUserProfile>).failure,
        isA<ValidationFailure>(),
      );

      final okSuspend = await repo.suspendDevotee(
        'u-shared-1',
        const SuspendDevoteeRequestDto(reason: 'Temporary disciplinary hold'),
      );
      expect(okSuspend, isA<PreacherSuccess<ApiUserProfile>>());
      expect(
        (okSuspend as PreacherSuccess<ApiUserProfile>).value.accountStatus,
        'SUSPENDED',
      );

      final okReactivate = await repo.reactivateDevotee('u-shared-1');
      expect(okReactivate, isA<PreacherSuccess<ApiUserProfile>>());
      expect(
        (okReactivate as PreacherSuccess<ApiUserProfile>).value.accountStatus,
        'ACTIVE',
      );

      final conflictReactivate = await repo.reactivateDevotee('u-shared-1');
      expect(conflictReactivate, isA<PreacherError<ApiUserProfile>>());

      final updatedRes = await repo.updateResidenceStatus(
        'u-shared-1',
        const DirectResidenceStatusRequestDto(
          residenceStatus: ResidenceStatus.nonResident,
          reason: 'Moved home for semester break',
        ),
      );
      expect(updatedRes, isA<PreacherSuccess<ApiUserProfile>>());
      expect(
        (updatedRes as PreacherSuccess<ApiUserProfile>).value.residenceStatus,
        'NON_RESIDENT',
      );
    });
  });

  group('PreacherDashboardScreen widget checks', () {
    testWidgets(
      'deduplicates overlapping devotees and enforces reject reason on 320 dp',
      (tester) async {
        tester.view.physicalSize = const Size(320, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              preacherRepositoryProvider.overrideWithValue(
                MockPreacherRepository(simulatedDelay: Duration.zero),
              ),
              groupRepositoryProvider.overrideWithValue(
                MockGroupRepository(),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const MediaQuery(
                data: MediaQueryData(
                  size: Size(320, 740),
                  textScaler: TextScaler.linear(2.0),
                ),
                child: Scaffold(body: PreacherDashboardScreen()),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Both lists contain Arjuna Das & Dhruv Pr (3 + 3 = 6 total, 4 unique).
        expect(find.textContaining('4 unique devotee(s)'), findsOneWidget);
        expect(find.textContaining('2 in both categories deduplicated'), findsOneWidget);
        expect(find.text('Arjuna Das'), findsOneWidget);
        expect(find.text('Dhruv Pr'), findsOneWidget);
        expect(find.text('Govinda Das'), findsOneWidget);
        expect(find.text('Shravan Pr'), findsOneWidget);

        // Switch to Registrations tab and verify Proposed Preacher Onboarding.
        final registrationsChip = find.widgetWithText(ChoiceChip, 'Registrations');
        await tester.ensureVisible(registrationsChip);
        await tester.pumpAndSettle();
        await tester.tap(registrationsChip);
        await tester.pumpAndSettle();
        expect(find.text('Pending Devotee Registrations'), findsOneWidget);
        expect(find.text('Preacher Onboarding [Proposed]'), findsOneWidget);

        // Tap Reject on first registration -> mandatory reason sheet blocks empty submit.
        final rejectBtn = find.text('Reject').first;
        await tester.ensureVisible(rejectBtn);
        await tester.pumpAndSettle();
        await tester.tap(rejectBtn);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Confirm Reject'));
        await tester.pumpAndSettle();
        expect(
          find.text('A rejection reason of at least 3 characters is required.'),
          findsOneWidget,
        );

        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();

        // Switch to Requests tab.
        final requestsChip = find.widgetWithText(ChoiceChip, 'Requests');
        await tester.ensureVisible(requestsChip);
        await tester.pumpAndSettle();
        await tester.tap(requestsChip);
        await tester.pumpAndSettle();
        expect(find.text('Pending Workflow Requests'), findsOneWidget);

        expect(tester.takeException(), isNull);
      },
    );
  });
}
