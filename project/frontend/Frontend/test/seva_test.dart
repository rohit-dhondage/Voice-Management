import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadhna_tracker/core/network/app_failure.dart';
import 'package:sadhna_tracker/core/session/session_controller.dart';
import 'package:sadhna_tracker/core/theme/app_theme.dart';
import 'package:sadhna_tracker/core/utils/date_time_utils.dart';
import 'package:sadhna_tracker/features/seva/data/mock_seva_repository.dart';
import 'package:sadhna_tracker/features/seva/data/seva_dtos.dart';
import 'package:sadhna_tracker/features/seva/data/seva_repository.dart';
import 'package:sadhna_tracker/features/seva/domain/seva_models.dart';
import 'package:sadhna_tracker/features/seva/presentation/seva_home_screen.dart';

void main() {
  group('MockSevaRepository rules', () {
    late MockSevaRepository repo;

    setUp(() {
      repo = MockSevaRepository(simulatedDelay: Duration.zero);
    });

    test('create, update, and withdraw pending request succeed', () async {
      final createdRes = await repo.createRequest(
        SevaRequestCreateDto(
          sevaId: 'seva-altar',
          slotId: 'slot-morning',
          requestedDate: AppDateTimeUtils.todayIstDate(),
          remarks: 'Initial note',
        ),
      );
      expect(createdRes, isA<SevaSuccess<SevaRequest>>());
      final created = (createdRes as SevaSuccess<SevaRequest>).value;
      expect(created.status, SevaRequestStatus.pending);
      expect(created.sevaName, 'Altar Cleaning');

      final updatedRes = await repo.updateRequest(
        created.id,
        const SevaRequestUpdateDto(
          slotId: 'slot-evening',
          remarks: 'Updated note',
        ),
      );
      expect(updatedRes, isA<SevaSuccess<SevaRequest>>());
      final updated = (updatedRes as SevaSuccess<SevaRequest>).value;
      expect(updated.slotId, 'slot-evening');
      expect(updated.remarks, 'Updated note');

      final withdrawRes = await repo.withdrawRequest(created.id);
      expect(withdrawRes, isA<SevaSuccess<void>>());

      // Withdrawn request cannot be edited afterward.
      final editAfterWithdraw = await repo.updateRequest(
        created.id,
        const SevaRequestUpdateDto(remarks: 'Should fail'),
      );
      expect(editAfterWithdraw, isA<SevaError<SevaRequest>>());
      expect(
        (editAfterWithdraw as SevaError<SevaRequest>).failure,
        isA<ConflictFailure>(),
      );
    });

    test('blocks editing and withdrawing non-pending request with 409', () async {
      // Seeded req-2 has ALTERNATIVE_SEVA_ASSIGNED status.
      final editRes = await repo.updateRequest(
        'req-2',
        const SevaRequestUpdateDto(remarks: 'Blocked edit'),
      );
      expect(editRes, isA<SevaError<SevaRequest>>());
      expect((editRes as SevaError<SevaRequest>).failure, isA<ConflictFailure>());

      final withdrawRes = await repo.withdrawRequest('req-2');
      expect(withdrawRes, isA<SevaError<void>>());
      expect((withdrawRes as SevaError<void>).failure, isA<ConflictFailure>());
    });

    test('change request enforces mandatory reason (400 field error)', () async {
      final res = await repo.createChangeRequest(
        'asg-1',
        const SevaAssignmentChangeRequestCreateDto(reason: 'no'),
      );
      expect(res, isA<SevaError<SevaChangeRequest>>());
      final failure = (res as SevaError<SevaChangeRequest>).failure;
      expect(failure, isA<ValidationFailure>());
      expect(failure.fieldErrors['reason'], isNotEmpty);

      final okRes = await repo.createChangeRequest(
        'asg-1',
        const SevaAssignmentChangeRequestCreateDto(
          requestedSlotId: 'slot-evening',
          reason: 'Morning exam conflict',
        ),
      );
      expect(okRes, isA<SevaSuccess<SevaChangeRequest>>());
    });

    test('completion report sets AWAITING_VERIFICATION / LATE_AWAITING_VERIFICATION',
        () async {
      // asg-1 is assigned today -> AWAITING_VERIFICATION
      final onTimeRes = await repo.reportCompletion(
        'asg-1',
        const SevaCompletionReportRequestDto(
          completed: true,
          remarks: 'Finished on time',
        ),
      );
      expect(onTimeRes, isA<SevaSuccess<SevaCompletion>>());
      expect(
        (onTimeRes as SevaSuccess<SevaCompletion>).value.verificationStatus,
        SevaVerificationStatus.awaitingVerification,
      );

      // asg-3 is assigned in previous week -> LATE_AWAITING_VERIFICATION
      final lateRes = await repo.reportCompletion(
        'asg-3',
        const SevaCompletionReportRequestDto(
          completed: true,
          remarks: 'Resubmitting late',
        ),
      );
      expect(lateRes, isA<SevaSuccess<SevaCompletion>>());
      expect(
        (lateRes as SevaSuccess<SevaCompletion>).value.verificationStatus,
        SevaVerificationStatus.lateAwaitingVerification,
      );
    });
  });

  group('SevaHomeScreen widget checks', () {
    testWidgets(
      'switches My Sevas, Requests, Roster on 320 dp with zero overflow',
      (tester) async {
        tester.view.physicalSize = const Size(320, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final container = ProviderContainer(
          overrides: [
            sevaRepositoryProvider.overrideWithValue(
              MockSevaRepository(simulatedDelay: Duration.zero),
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
                child: Scaffold(body: SevaHomeScreen()),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // My Sevas section shows assigned Sevas and offering window note.
        expect(find.text('Assigned Sevas'), findsOneWidget);
        expect(find.text('Morning Offering'), findsOneWidget);
        expect(find.textContaining('5:00 AM – 10:00 AM IST'), findsOneWidget);
        expect(find.text('Completion History'), findsOneWidget);

        // Requests section shows ALTERNATIVE_SEVA_ASSIGNED & New Seva Request.
        await tester.tap(find.text('Requests'));
        await tester.pumpAndSettle();
        expect(find.text('My Seva Requests'), findsOneWidget);
        expect(find.text('New Seva Request'), findsOneWidget);
        expect(find.text('Alternative Assigned'), findsOneWidget);

        // Roster section shows Monday–Sunday range and seeded roster devotees.
        await tester.tap(find.text('Roster'));
        await tester.pumpAndSettle();
        expect(find.text('Monday – Sunday (IST)'), findsOneWidget);
        expect(find.text('Dhruv Pr'), findsOneWidget);

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'active IM sees Seva Exempt banner and cannot create new Seva requests',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final container = ProviderContainer(
          overrides: [
            sevaRepositoryProvider.overrideWithValue(
              MockSevaRepository(simulatedDelay: Duration.zero),
            ),
          ],
        );
        addTearDown(container.dispose);
        container.read(sessionControllerProvider.notifier).useMockIm();

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.light,
              home: const Scaffold(body: SevaHomeScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Seva Exempt (Active IM)'), findsOneWidget);
        expect(find.text('Report Completion'), findsNothing);

        await tester.tap(find.text('Requests'));
        await tester.pumpAndSettle();
        expect(find.text('New Seva Request'), findsNothing);

        expect(tester.takeException(), isNull);
      },
    );
  });
}
