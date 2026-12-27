import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadhna_tracker/core/network/app_failure.dart';
import 'package:sadhna_tracker/core/theme/app_theme.dart';
import 'package:sadhna_tracker/features/im/data/im_dtos.dart';
import 'package:sadhna_tracker/features/im/data/im_repository.dart';
import 'package:sadhna_tracker/features/im/data/mock_im_repository.dart';
import 'package:sadhna_tracker/features/im/domain/im_models.dart';
import 'package:sadhna_tracker/features/im/presentation/im_dashboard_screen.dart';
import 'package:sadhna_tracker/features/seva/domain/seva_models.dart';
import 'package:sadhna_tracker/shared/models/decision_request.dart';

void main() {
  group('MockImRepository v0.4.0 rules', () {
    late MockImRepository repo;

    setUp(() {
      repo = MockImRepository(
        simulatedDelay: Duration.zero,
        clock: () => DateTime.utc(2026, 12, 25, 6, 0),
      );
    });

    test('blocks assigning Seva to active IM account with 409', () async {
      final res = await repo.createAssignment(
        SevaAssignmentCreateRequestDto(
          devoteeId: MockImRepository.mockImUserId,
          sevaId: 'seva-morning-offering',
          assignmentDate: DateTime(2026, 12, 26),
        ),
      );
      expect(res, isA<ImError<SevaAssignmentData>>());
      expect(
        (res as ImError<SevaAssignmentData>).failure,
        isA<ConflictFailure>(),
      );
    });

    test('requires non-empty overrideReason when overriding frequency limit',
        () async {
      final bad = await repo.createAssignment(
        SevaAssignmentCreateRequestDto(
          devoteeId: 'u-dev-1',
          sevaId: 'seva-corridor-area',
          assignmentDate: DateTime(2026, 12, 26),
          overrideFrequencyLimit: true,
          overrideReason: '  ',
        ),
      );
      expect(bad, isA<ImError<SevaAssignmentData>>());
      expect(
        (bad as ImError<SevaAssignmentData>).failure,
        isA<ValidationFailure>(),
      );

      final ok = await repo.createAssignment(
        SevaAssignmentCreateRequestDto(
          devoteeId: 'u-dev-1',
          sevaId: 'seva-corridor-area',
          assignmentDate: DateTime(2026, 12, 26),
          overrideFrequencyLimit: true,
          overrideReason: 'Needed for Sunday festival',
        ),
      );
      expect(ok, isA<ImSuccess<SevaAssignmentData>>());
    });

    test('rejects capacity below already assigned count on future dates',
        () async {
      // seva-prasadam-area has 2 assigned tomorrow (iasg-1 & iasg-2)
      final bad = await repo.updateSevaCapacity(
        'seva-prasadam-area',
        const ImSevaCapacityUpdateRequestDto(capacityPerDay: 1),
      );
      expect(bad, isA<ImError<SevaCatalogueItem>>());
      expect(
        (bad as ImError<SevaCatalogueItem>).failure.code,
        'CAPACITY_BELOW_ASSIGNED',
      );

      final ok = await repo.updateSevaCapacity(
        'seva-prasadam-area',
        const ImSevaCapacityUpdateRequestDto(capacityPerDay: 3),
      );
      expect(
        (ok as ImSuccess<SevaCatalogueItem>).value.capacityPerDay,
        3,
      );
    });

    test('enforces mandatory rejection reason and transitions late status',
        () async {
      final badComp = await repo.decideCompletion(
        'icmp-1',
        const DecisionRequestDto(decision: DecisionAction.reject, reason: 'no'),
      );
      expect(badComp, isA<ImError<SevaCompletion>>());
      expect(
        (badComp as ImError<SevaCompletion>).failure,
        isA<ValidationFailure>(),
      );

      final okComp = await repo.decideCompletion(
        'icmp-2',
        const DecisionRequestDto(
          decision: DecisionAction.reject,
          reason: 'Please confirm timing with kitchen team',
        ),
      );
      expect(okComp, isA<ImSuccess<SevaCompletion>>());
      expect(
        (okComp as ImSuccess<SevaCompletion>).value.verificationStatus,
        SevaVerificationStatus.lateRejected,
      );
    });

    test('releases assignment and resigns active IM appointment', () async {
      final rel = await repo.updateAssignment(
        'iasg-1',
        const SevaAssignmentUpdateRequestDto(status: 'RELEASED'),
      );
      expect(
        (rel as ImSuccess<SevaAssignmentData>).value.status,
        SevaAssignmentDataStatus.released,
      );

      final resigned = await repo.resignAppointment();
      expect(
        (resigned as ImSuccess<ImAppointmentData>).value.status,
        ImAppointmentStatus.ended,
      );
    });
  });

  group('ImDashboardScreen v0.4.0 widget checks', () {
    testWidgets('switches all 5 sections cleanly on 320 dp @ 2.0x text scale',
        (tester) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            imRepositoryProvider.overrideWithValue(
              MockImRepository(
                simulatedDelay: Duration.zero,
                clock: () => DateTime.utc(2026, 12, 25, 6, 0),
              ),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.dark,
            home: const MediaQuery(
              data: MediaQueryData(
                size: Size(320, 740),
                textScaler: TextScaler.linear(2.0),
              ),
              child: Scaffold(body: ImDashboardScreen()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Active IM • Seva Exempt'), findsOneWidget);
      expect(find.text('Pending Completion Reports'), findsOneWidget);

      Future<void> openSection(String label) async {
        final chip = find.widgetWithText(ChoiceChip, label);
        await tester.ensureVisible(chip);
        await tester.pumpAndSettle();
        await tester.tap(chip);
        await tester.pumpAndSettle();
      }

      await openSection('Shortages');
      expect(find.text('Unfilled Seva Shortages'), findsOneWidget);

      await openSection('Catalogue');
      expect(find.text('Seva Capacity (Future Dates)'), findsOneWidget);

      await openSection('Assign');
      expect(find.text('Assign Devotee to Seva'), findsOneWidget);
      expect(find.text('Released'), findsWidgets);

      await openSection('Appointment');
      expect(find.text('Resign as Active IM'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });
  });
}
