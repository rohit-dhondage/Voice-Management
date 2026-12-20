import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadhna_tracker/core/network/app_failure.dart';
import 'package:sadhna_tracker/core/theme/app_theme.dart';
import 'package:sadhna_tracker/core/utils/date_time_utils.dart';
import 'package:sadhna_tracker/features/im/data/im_dtos.dart';
import 'package:sadhna_tracker/features/im/data/im_repository.dart';
import 'package:sadhna_tracker/features/im/data/mock_im_repository.dart';
import 'package:sadhna_tracker/features/im/domain/im_models.dart';
import 'package:sadhna_tracker/features/im/presentation/im_dashboard_screen.dart';
import 'package:sadhna_tracker/features/seva/domain/seva_models.dart';
import 'package:sadhna_tracker/shared/models/decision_request.dart';

void main() {
  group('MockImRepository rules', () {
    late MockImRepository repo;

    setUp(() {
      repo = MockImRepository(simulatedDelay: Duration.zero);
    });

    test('blocks assigning Seva to active IM account with 409', () async {
      final res = await repo.createAssignment(
        SevaAssignmentCreateRequestDto(
          devoteeId: MockImRepository.mockImUserId,
          sevaId: 'seva-morning-offering',
          slotId: 'slot-morning',
          assignmentDate: AppDateTimeUtils.todayIstDate(),
        ),
      );
      expect(res, isA<ImError<SevaAssignment>>());
      expect((res as ImError<SevaAssignment>).failure, isA<ConflictFailure>());
    });

    test('marks alternative allocation as ALTERNATIVE_SEVA_ASSIGNED', () async {
      // ireq-1 requested seva-morning-offering / slot-morning
      final assignRes = await repo.createAssignment(
        SevaAssignmentCreateRequestDto(
          devoteeId: 'u-dev-1',
          sevaId: 'seva-prasadam-area',
          slotId: 'slot-evening',
          assignmentDate: AppDateTimeUtils.todayIstDate(),
          requestId: 'ireq-1',
        ),
      );
      expect(assignRes, isA<ImSuccess<SevaAssignment>>());

      final reqsRes = await repo.fetchRequests();
      final req1 = (reqsRes as ImSuccess<List<SevaRequest>>)
          .value
          .firstWhere((r) => r.id == 'ireq-1');
      expect(req1.status, SevaRequestStatus.alternativeSevaAssigned);
    });

    test('enforces mandatory rejection reason on completion & change requests',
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

      final badChg = await repo.decideChangeRequest(
        'ichg-1',
        const DecisionRequestDto(decision: DecisionAction.reject, reason: ''),
      );
      expect(badChg, isA<ImError<SevaChangeRequest>>());
    });
  });

  group('ImDashboardScreen widget checks', () {
    testWidgets(
      'switches all 6 sections cleanly on 320 dp @ 2.0x text scale',
      (tester) async {
        tester.view.physicalSize = const Size(320, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              imRepositoryProvider.overrideWithValue(
                MockImRepository(simulatedDelay: Duration.zero),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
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
        expect(find.text('Incoming Seva Requests'), findsOneWidget);

        Future<void> openSection(String label) async {
          final chip = find.widgetWithText(ChoiceChip, label);
          await tester.ensureVisible(chip);
          await tester.pumpAndSettle();
          await tester.tap(chip);
          await tester.pumpAndSettle();
        }

        await openSection('Completions');
        expect(find.text('Pending Completion Reports'), findsOneWidget);

        await openSection('Changes');
        expect(find.text('Assignment Change Requests'), findsOneWidget);

        await openSection('Slots');
        expect(find.text('Seva Slots & Capacity'), findsOneWidget);

        await openSection('Shortages');
        expect(find.text('Unfilled Seva Shortages'), findsOneWidget);

        await openSection('Appointment');
        expect(find.text('IM Appointment [Proposed]'), findsOneWidget);

        expect(tester.takeException(), isNull);
      },
    );
  });
}
