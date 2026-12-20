import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadhna_tracker/core/session/session_controller.dart';
import 'package:sadhna_tracker/features/leaderboards/data/leaderboard_repository.dart';
import 'package:sadhna_tracker/features/leaderboards/data/mock_leaderboard_repository.dart';
import 'package:sadhna_tracker/features/leaderboards/domain/leaderboard_models.dart';
import 'package:sadhna_tracker/main.dart';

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

      // Arjuna seed scores: 88.0, 88.0 (tie #1), 83.5 (#3), 80.0 (#4), 77.0, 77.0 (tie #5) -> 6 entries!
      expect(board.entries.map((e) => e.rank).toList(), <int>[1, 1, 3, 4, 5, 5]);
      expect(board.entries.length, 6);
      // Secondary ordering by uniqueId for tied #1: GGD-00009 before GGD-00010.
      expect(board.entries[0].uniqueId, 'GGD-00009');
      expect(board.entries[1].uniqueId, 'GGD-00010');
    });
  });

  group('LeaderboardsScreen role visibility', () {
    testWidgets('devotee sees Top 5 only (no full toggle) on 320 dp',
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
      expect(tester.takeException(), isNull);
    });

    testWidgets('preacher can toggle full rankings and filter groups',
        (tester) async {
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
          child: const SadhnaTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ranks'));
      await tester.pumpAndSettle();

      expect(find.text('Show Full Rankings'), findsOneWidget);
      expect(find.text('Nakula'), findsOneWidget);
      expect(find.text('Yudhishtir'), findsOneWidget);

      await tester.tap(find.text('Combined'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Show Full Rankings'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Full Scope'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
