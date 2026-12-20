import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadhna_tracker/core/network/app_failure.dart';
import 'package:sadhna_tracker/core/theme/app_theme.dart';
import 'package:sadhna_tracker/features/preacher/data/mock_preacher_repository.dart';
import 'package:sadhna_tracker/features/preacher/data/preacher_repository.dart';
import 'package:sadhna_tracker/features/preacher/domain/preacher_models.dart';
import 'package:sadhna_tracker/features/preacher/presentation/preacher_dashboard_screen.dart';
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
