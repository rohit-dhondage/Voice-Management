import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadhna_tracker/core/session/session_controller.dart';
import 'package:sadhna_tracker/core/theme/app_theme.dart';
import 'package:sadhna_tracker/features/sadhana/data/dio_sadhana_repository.dart';
import 'package:sadhna_tracker/features/sadhana/data/mock_sadhna_repository.dart';
import 'package:sadhna_tracker/features/sadhana/data/sadhana_dtos.dart';
import 'package:sadhna_tracker/features/sadhana/data/sadhana_repository.dart';
import 'package:sadhna_tracker/features/sadhana/domain/sadhana_models.dart';
import 'package:sadhna_tracker/features/sadhana/presentation/sadhana_entry_screen.dart';
import 'package:sadhna_tracker/features/sadhana/presentation/sadhana_home_screen.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this._handler);

  final Future<ResponseBody> Function(RequestOptions options) _handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      _handler(options);
}

void main() {
  group('Sadhana v0.4.0 models & mock rules', () {
    test('removes bunks/sleeps, uses MINUTES for SKILL_LEARNING, drops ROUNDS/COUNT',
        () {
      final codes = MockSadhanaRepository.activities.map((a) => a.code).toList();
      expect(codes, isNot(contains('COLLEGE_CLASS_BUNKS')));
      expect(codes, isNot(contains('COLLEGE_CLASS_SLEEPS')));

      final skill = MockSadhanaRepository.activities
          .firstWhere((a) => a.code == 'SKILL_LEARNING');
      expect(skill.unit, SadhanaUnit.minutes);
      expect(skill.valueType, SadhanaValueType.integer);

      final unitApiValues = SadhanaUnit.values.map((u) => u.apiValue).toList();
      expect(unitApiValues, isNot(contains('ROUNDS')));
      expect(unitApiValues, isNot(contains('COUNT')));
    });

    test('DioSadhanaRepository parses v0.4.0 DTOs and calls un-gated stats/audit APIs',
        () async {
      final calledPaths = <String>[];
      final dio = Dio(BaseOptions(baseUrl: 'http://10.0.2.2:8080/api/v1'));
      dio.httpClientAdapter = _FakeAdapter((options) async {
        calledPaths.add(options.path);
        if (options.path == '/sadhana/activities') {
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":[{"id":"a1","code":"WAKE_UP_TIME","name":"Wake Up","category":"BODY","valueType":"TIME","unit":"HH_MM","weeklyMaxMarks":175,"notDoneValue":"23:59","slabs":[{"upToAndIncluding":"04:00","marks":25},{"upToAndIncluding":null,"marks":-5}],"configVersion":"2026.12.22-v1"}],"meta":null}',
            200,
            headers: <String, List<String>>{
              Headers.contentTypeHeader: <String>['application/json'],
            },
          );
        }
        if (options.path == '/sadhana/me/stats') {
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":{"currentStreakDays":14,"bestStreakDays":28,"totalDaysFilled":90,"daysFilledInMonth":18,"eligibleDaysInMonth":22,"monthlyConsistencyPercent":81.82,"previousMonthDaysFilled":25,"asOfIstDate":"2026-12-25"},"meta":null}',
            200,
            headers: <String, List<String>>{
              Headers.contentTypeHeader: <String>['application/json'],
            },
          );
        }
        if (options.path == '/sadhana/me/entries/e1/audit-history') {
          return ResponseBody.fromString(
            '{"success":true,"message":"OK","data":[{"id":"au1","action":"CORRECTED","actorId":"u1","actorName":"Dev","reason":"Fix","timestamp":"2026-12-21T16:00:00Z"}],"meta":null}',
            200,
            headers: <String, List<String>>{
              Headers.contentTypeHeader: <String>['application/json'],
            },
          );
        }
        return ResponseBody.fromString(
          '{"success":true,"message":"OK","data":{"weekStartDate":"2026-12-21","weekEndDate":"2026-12-27","locked":false,"weeklyTotalScore":120,"finalWeeklyPercentage":84.5,"configVersion":"2026.12.22-v1","categorySummaries":[{"category":"BODY","marksObtained":400,"maxMarks":525,"percentage":76.19}],"weeklyTargetProgress":[{"activityCode":"SP_BOOK_READING_MINUTES","activityName":"SP Book Reading","totalSoFar":120,"weeklyTarget":270,"maxMarks":120,"marksSoFar":53.33}],"entries":[{"id":"e1","userId":"u1","entryDate":"2026-12-21","activities":[{"activityId":"a1","activityName":"Wake Up","value":"04:00","marks":25}],"calculatedScore":85,"cardFillingMarks":5,"late":false,"configVersion":"2026.12.22-v1","locked":false,"createdAt":"2026-12-21T15:00:00Z","updatedAt":"2026-12-21T15:00:00Z"}]},"meta":null}',
          200,
          headers: <String, List<String>>{
            Headers.contentTypeHeader: <String>['application/json'],
          },
        );
      });

      final repo = DioSadhanaRepository(dio);
      final acts = (await repo.fetchActivities()
              as SadhanaSuccess<List<SadhanaActivityDefinition>>)
          .value;
      expect(acts.single.weeklyMaxMarks, 175);
      expect(acts.single.notDoneValue, '23:59');
      expect(acts.single.slabs?.length, 2);
      expect(acts.single.configVersion, '2026.12.22-v1');

      final week =
          (await repo.fetchCurrentWeek() as SadhanaSuccess<SadhanaWeek>).value;
      expect(week.finalWeeklyPercentage, 84.5);
      expect(week.categorySummaries.single.percentage, 76.19);
      expect(week.weeklyTargetProgress.single.weeklyTarget, 270);
      expect(week.entries.single.cardFillingMarks, 5);
      expect(week.entries.single.late, isFalse);

      // Un-gated endpoints now make real HTTP calls.
      final stats = (await repo.fetchStats() as SadhanaSuccess<SadhanaStats?>).value;
      expect(stats?.currentStreakDays, 14);
      expect(stats?.bestStreakDays, 28);
      final audit = (await repo.fetchEntryAuditHistory('e1')
              as SadhanaSuccess<List<SadhanaAuditItem>>)
          .value;
      expect(audit.single.action, 'CORRECTED');
      expect(calledPaths, contains('/sadhana/me/stats'));
      expect(calledPaths, contains('/sadhana/me/entries/e1/audit-history'));
    });

    test('MockSadhanaRepository applies finalized group rules (13/30/30, Yudhishtir, 600)',
        () async {
      final repo = MockSadhanaRepository(simulatedDelay: Duration.zero);
      final yud = (await repo.fetchActivities(groupId: 'grp-yudhishtir')
              as SadhanaSuccess<List<SadhanaActivityDefinition>>)
          .value;
      expect(yud.any((a) => a.code == 'STUDY_HOURS'), isFalse);
      expect(yud.firstWhere((a) => a.code == 'SKILL_LEARNING').weeklyTarget, 600);

      final nak = (await repo.fetchActivities(groupId: 'grp-nakula')
              as SadhanaSuccess<List<SadhanaActivityDefinition>>)
          .value;
      expect(nak.firstWhere((a) => a.code == 'STUDY_HOURS').weeklyTarget, 13);

      final arj = (await repo.fetchActivities(groupId: 'grp-arjuna')
              as SadhanaSuccess<List<SadhanaActivityDefinition>>)
          .value;
      expect(arj.firstWhere((a) => a.code == 'STUDY_HOURS').weeklyTarget, 30);
    });

    testWidgets('SadhanaHomeScreen shows server streak stats instead of placeholders',
        (tester) async {
      final container = ProviderContainer(
        overrides: [
          sadhanaRepositoryProvider.overrideWithValue(
            MockSadhanaRepository(
              simulatedDelay: Duration.zero,
              clock: () => DateTime.utc(2026, 12, 25, 6, 0),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.read(sessionControllerProvider.notifier).useMockDevotee();

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.dark,
            home: const Scaffold(body: SadhanaHomeScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('12'), findsOneWidget);
      expect(find.text('21'), findsOneWidget);
      expect(find.text('Pending stats API'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    test('request DTOs never serialize scores', () {
      final dto = SadhanaEntryCreateRequestDto(
        entryDate: DateTime(2026, 12, 25),
        activities: const <SadhanaActivityInputDto>[
          SadhanaActivityInputDto(activityId: 'a1', value: '04:00'),
        ],
      );
      final json = dto.toJson();
      expect(json.containsKey('score'), isFalse);
      expect(json.containsKey('calculatedScore'), isFalse);
      expect(json.containsKey('userId'), isFalse);
    });

    testWidgets(
      'SadhanaEntryScreen has no auto-filled defaults and blocks partial submit',
      (tester) async {
        final today = DateTime(2026, 12, 25); // Fri in open week (Dec 21-27)
        final container = ProviderContainer(
          overrides: [
            sadhanaRepositoryProvider.overrideWithValue(
              MockSadhanaRepository(
                simulatedDelay: Duration.zero,
                clock: () => DateTime.utc(2026, 12, 25, 6, 0),
              ),
            ),
          ],
        );
        addTearDown(container.dispose);
        container.read(sessionControllerProvider.notifier).useMockDevotee();

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.dark,
              home: SadhanaEntryScreen(entryDate: today),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Tap to pick time'), findsWidgets);
        await tester.tap(find.text('Submit Sadhana Card'));
        await tester.pumpAndSettle();

        expect(
          find.text('Please review the highlighted fields before saving.'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
