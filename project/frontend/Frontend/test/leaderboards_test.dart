import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadhna_tracker/core/session/session_controller.dart';
import 'package:sadhna_tracker/core/theme/app_theme.dart';
import 'package:sadhna_tracker/features/groups/data/group_repository.dart';
import 'package:sadhna_tracker/features/groups/domain/group_models.dart';
import 'package:sadhna_tracker/features/leaderboards/data/leaderboard_repository.dart';
import 'package:sadhna_tracker/features/leaderboards/data/mock_leaderboard_repository.dart';
import 'package:sadhna_tracker/features/leaderboards/domain/leaderboard_models.dart';
import 'package:sadhna_tracker/features/leaderboards/presentation/leaderboards_screen.dart';
import 'package:sadhna_tracker/main.dart';

class _CustomGroupRepository implements GroupRepository {
  @override
  Future<GroupResult<List<GroupSummary>>> fetchGroups() async {
    return const GroupSuccess<List<GroupSummary>>(<GroupSummary>[
      GroupSummary(id: 'grp-nakula', name: 'Nakula'),
      GroupSummary(id: 'grp-arjuna', name: 'Arjuna'),
      GroupSummary(id: 'grp-bhima', name: 'Bhima'),
      GroupSummary(id: 'grp-yudhishtir', name: 'Yudhishtir'),
      GroupSummary(id: 'grp-custom', name: 'Sahadeva'),
    ]);
  }
}

void main() {
  group('MockLeaderboardRepository ranking rules', () {
    test('uses competition ranking (1, 1, 3) and includes ties crossing rank 5',
        () async {
      final repo = MockLeaderboardRepository(simulatedDelay: Duration.zero);

      final res = await repo.fetchWeeklyGroup(
        groupId: 'grp-arjuna',
        full: false,
      );
      final board = (res as LeaderboardSuccess<LeaderboardBoard>).value;

      // Arjuna seed scores: 88.00, 88.00 (tie #1), 83.50 (#3), 80.00 (#4), 77.00, 77.00 (tie #5) -> 6 entries!
      expect(board.entries.map((e) => e.rank).toList(), <int>[1, 1, 3, 4, 5, 5]);
      expect(board.entries.length, 6);
      // Secondary ordering by uniqueId for tied #1: GGD-00009 before GGD-00010.
      expect(board.entries[0].uniqueId, 'GGD-00009');
      expect(board.entries[1].uniqueId, 'GGD-00010');
    });

    test('supports metricType CONSISTENCY with distinct 2-decimal scores',
        () async {
      final repo = MockLeaderboardRepository(simulatedDelay: Duration.zero);

      final res = await repo.fetchWeeklyGroup(
        groupId: 'grp-arjuna',
        metricType: LeaderboardMetricType.consistency,
        full: false,
      );
      final board = (res as LeaderboardSuccess<LeaderboardBoard>).value;

      expect(board.entries.first.score, 100.00);
      expect(board.entries[1].score, 85.71);
      expect(board.entries[2].score, 85.71);
      expect(board.entries[1].rank, 2);
      expect(board.entries[2].rank, 2);
    });
  });

  group('LeaderboardsScreen role visibility & v0.4.0 features', () {
    testWidgets(
        'devotee sees Top 5, 2 decimals, metricType toggle, no full toggle on 320 dp',
        (tester) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final container = ProviderContainer(
        overrides: [
          leaderboardRepositoryProvider.overrideWithValue(
            MockLeaderboardRepository(simulatedDelay: Duration.zero),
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

      await tester.tap(find.text('Ranks'));
      await tester.pumpAndSettle();

      expect(find.text('My Rankings'), findsOneWidget);
      expect(find.text('Top 5 & Ties'), findsOneWidget);
      expect(find.text('Show Full Rankings'), findsNothing);
      expect(find.widgetWithText(ChoiceChip, 'Percentage'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Consistency'), findsOneWidget);
      expect(find.textContaining(RegExp(r'^\d+\.\d{2}%$')), findsWidgets);

      final consistencyChip = find.widgetWithText(ChoiceChip, 'Consistency');
      await tester.ensureVisible(consistencyChip);
      await tester.tap(consistencyChip);
      await tester.pumpAndSettle();
      expect(find.text('85.71%'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'preacher loads group chips from groups repository and toggles full rankings',
        (tester) async {
      final container = ProviderContainer(
        overrides: [
          leaderboardRepositoryProvider.overrideWithValue(
            MockLeaderboardRepository(simulatedDelay: Duration.zero),
          ),
          groupRepositoryProvider.overrideWithValue(_CustomGroupRepository()),
        ],
      );
      addTearDown(container.dispose);
      container.read(sessionControllerProvider.notifier).useMockPreacher();

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const SadhnaTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ranks'));
      await tester.pumpAndSettle();

      expect(find.text('Show Full Rankings'), findsOneWidget);
      expect(find.widgetWithText(FilterChip, 'Nakula'), findsOneWidget);
      expect(find.widgetWithText(FilterChip, 'Yudhishtir'), findsOneWidget);
      // Proves groups come from groupRepositoryProvider, not a hardcoded list.
      expect(find.widgetWithText(FilterChip, 'Sahadeva'), findsOneWidget);

      await tester.tap(find.text('Combined'));
      await tester.pumpAndSettle();
      final fullToggle = find.text('Show Full Rankings');
      await tester.ensureVisible(fullToggle);
      await tester.tap(fullToggle);
      await tester.pumpAndSettle();

      expect(find.textContaining('Full Scope'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders cleanly at 320 dp with 2.0x text scale',
        (tester) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final container = ProviderContainer(
        overrides: [
          leaderboardRepositoryProvider.overrideWithValue(
            MockLeaderboardRepository(simulatedDelay: Duration.zero),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.read(sessionControllerProvider.notifier).useMockPreacher();

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.dark,
            home: const Scaffold(body: LeaderboardsScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('My Rankings'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
