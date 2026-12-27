import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadhna_tracker/core/session/session_controller.dart';
import 'package:sadhna_tracker/core/utils/date_time_utils.dart';
import 'package:sadhna_tracker/features/sadhana/data/mock_sadhna_repository.dart';
import 'package:sadhna_tracker/features/sadhana/data/sadhana_dtos.dart';
import 'package:sadhna_tracker/features/sadhana/data/sadhana_repository.dart';
import 'package:sadhna_tracker/features/sadhana/domain/sadhana_models.dart';
import 'package:sadhna_tracker/main.dart';

void main() {
  group('MockSadhanaRepository business rules', () {
    test('blocks editing AND creating new entries in a locked week with 409',
        () async {
      DateTime fixedClock() => DateTime.utc(2026, 12, 23, 6, 0); // Wed IST
      final repo = MockSadhanaRepository(
        simulatedDelay: Duration.zero,
        clock: fixedClock,
      );
      final prevWeekStart = AppDateTimeUtils.weekStartMonday(
        AppDateTimeUtils.todayIstDate(),
      ).subtract(const Duration(days: 7));

      final prevWeekRes = await repo.fetchWeek(prevWeekStart);
      final prevWeek = (prevWeekRes as SadhanaSuccess<SadhanaWeek>).value;
      expect(prevWeek.locked, isTrue);

      // Editing existing locked entry fails with 409 WEEK_LOCKED.
      final lockedEntry = prevWeek.entries.first;
      final editRes = await repo.correctEntry(
        lockedEntry.id,
        const SadhanaEntryCorrectRequestDto(
          activities: <SadhanaActivityInputDto>[
            SadhanaActivityInputDto(activityId: 'act-day-rest', value: 20),
          ],
          correctionReason: 'Trying to edit locked entry',
        ),
      );
      expect(editRes, isA<SadhanaError<SadhanaEntry>>());
      expect(
        (editRes as SadhanaError<SadhanaEntry>).failure.code,
        'WEEK_LOCKED',
      );

      // Use an intentionally unseeded day inside a locked week (2 weeks ago, day 5).
      final unseededLockedDay = prevWeekStart.subtract(const Duration(days: 2));
      final createRes = await repo.createEntry(
        SadhanaEntryCreateRequestDto(
          entryDate: unseededLockedDay,
          activities: const <SadhanaActivityInputDto>[
            SadhanaActivityInputDto(activityId: 'act-day-rest', value: 20),
          ],
        ),
      );
      expect(createRes, isA<SadhanaError<SadhanaEntry>>());
      expect(
        (createRes as SadhanaError<SadhanaEntry>).failure.code,
        'WEEK_LOCKED',
      );
    });

    test('preserves original createdAt and logs audit history on correction',
        () async {
      final repo = MockSadhanaRepository(simulatedDelay: Duration.zero);
      final currentWeekRes = await repo.fetchCurrentWeek();
      final currentWeek = (currentWeekRes as SadhanaSuccess<SadhanaWeek>).value;
      final entry = currentWeek.entries.first;

      final editRes = await repo.correctEntry(
        entry.id,
        const SadhanaEntryCorrectRequestDto(
          activities: <SadhanaActivityInputDto>[
            SadhanaActivityInputDto(activityId: 'act-day-rest', value: 25),
            SadhanaActivityInputDto(
              activityId: 'act-cleanliness',
              value: true,
            ),
          ],
          correctionReason: 'Updated day rest minutes',
        ),
      );

      final updated = (editRes as SadhanaSuccess<SadhanaEntry>).value;
      expect(updated.createdAt, entry.createdAt);

      final auditRes = await repo.fetchEntryAuditHistory(entry.id);
      final audit = (auditRes as SadhanaSuccess<List<SadhanaAuditItem>>).value;
      expect(audit.any((item) => item.action == 'CORRECTED'), isTrue);
    });
  });

  group('Sadhana screens widget checks', () {
    testWidgets('renders home, switches to locked previous week, opens entry & history on 320 dp',
        (tester) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final container = ProviderContainer(
        overrides: [
          sadhanaRepositoryProvider.overrideWithValue(
            MockSadhanaRepository(
              simulatedDelay: Duration.zero,
              clock: () => DateTime.utc(2026, 12, 23, 6, 0),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.read(sessionControllerProvider.notifier).useMockDevotee();

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const SadhnaTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('CURRENT WEEK SCORE'), findsOneWidget);
      expect(find.text('MONTHLY AVERAGE'), findsOneWidget);
      expect(find.text('Monday – Sunday'), findsOneWidget);

      // Go to previous week (permanently locked).
      await tester.tap(find.byTooltip('Previous week'));
      await tester.pumpAndSettle();
      expect(find.text('Locked Permanently'), findsOneWidget);

      // Open locked entry in read-only mode.
      final viewLockedBtn = find.text('View Locked Entry');
      await tester.ensureVisible(viewLockedBtn);
      await tester.tap(viewLockedBtn);
      await tester.pumpAndSettle();

      expect(find.textContaining('permanently locked'), findsOneWidget);
      expect(find.text('Body'), findsOneWidget);
      expect(find.text('Soul'), findsOneWidget);
      expect(find.text('Studies & Cleanliness'), findsOneWidget);
      expect(find.text('Save Correction'), findsNothing);

      // Go back to Sadhana home and open History.
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      final historyBtn = find.text('View Full History');
      await tester.ensureVisible(historyBtn);
      await tester.tap(historyBtn);
      await tester.pumpAndSettle();

      expect(find.text('Sadhana History'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
