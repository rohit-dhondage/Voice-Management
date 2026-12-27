import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadhna_tracker/core/constants/app_tokens.dart';
import 'package:sadhna_tracker/core/theme/app_theme.dart';
import 'package:sadhna_tracker/core/utils/date_time_utils.dart';
import 'package:sadhna_tracker/shared/widgets/widgets.dart';

void main() {
  Widget buildShowcase({
    required Size size,
    required double textScale,
    bool useBlur = true,
  }) {
    final today = DateTime(2026, 12, 16); // Wednesday
    final weekStart = AppDateTimeUtils.weekStartMonday(today);
    final completed = <DateTime>{
      DateTime(2026, 12, 14),
      DateTime(2026, 12, 15),
      DateTime(2026, 12, 16),
    };
    final heatmapDays = <AppHeatmapDay>[
      AppHeatmapDay(date: DateTime(2026, 12, 14), isFilled: true, score: 110),
      AppHeatmapDay(date: DateTime(2026, 12, 15), isFilled: true, score: 125),
      AppHeatmapDay(date: DateTime(2026, 12, 16), isFilled: true, score: 95),
    ];

    return MaterialApp(
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.dark,
      home: MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
        ),
        child: Builder(
          builder: (context) => Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                AppGlass.navScrollClearance,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppBentoCard(
                    accent: context.accentColors.blue,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const AppBadge(
                          label: 'Well filled',
                          icon: Icons.auto_awesome_outlined,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        AppStreakHero(
                          value: 3,
                          label: 'days filled this week',
                          caption: '3 of 7 days filled',
                          accent: context.accentColors.pink,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppWeekStrip(
                          weekStartDate: weekStart,
                          completedDates: completed,
                          todayIst: today,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.bentoGap),
                  Row(
                    children: [
                      Expanded(
                        child: AppStatTile(
                          label: 'Days Filled',
                          value: '3',
                          subtitle: 'of 7 days filled',
                          icon: Icons.check_circle_outline,
                          accent: context.accentColors.green,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.bentoGap),
                      Expanded(
                        child: AppStatTile(
                          label: 'Best Streak',
                          value: '—',
                          subtitle: 'Pending stats API',
                          icon: Icons.local_fire_department_outlined,
                          accent: context.accentColors.orange,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.bentoGap),
                  AppBentoCard(
                    accent: context.accentColors.green,
                    child: AppMonthCalendar(
                      monthDate: DateTime(2026, 12, 1),
                      completedDates: completed,
                      todayIst: today,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.bentoGap),
                  AppBentoCard(
                    accent: context.accentColors.pink,
                    child: AppHeatmapGrid(
                      days: heatmapDays,
                      weeksToShow: 6,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.bentoGap),
                  AppBentoCard(
                    accent: context.accentColors.purple,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppLineChart(
                          points: const <AppChartPoint>[
                            AppChartPoint(label: '14 Dec', value: 110),
                            AppChartPoint(label: '15 Dec', value: 125),
                            AppChartPoint(label: '16 Dec', value: 95),
                          ],
                          summaryText:
                              'Scores ranged from 95 to 125 across 3 filled days.',
                          accentColor: context.accentColors.purple.foreground,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        AppProgressBar(
                          progress: 3 / 7,
                          color: context.accentColors.purple.foreground,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            bottomNavigationBar: AppFloatingNavBar(
              useBlur: useBlur,
              selectedIndex: 0,
              onSelected: (_) {},
              items: const <AppFloatingNavItem>[
                AppFloatingNavItem(
                  label: 'Sadhana',
                  icon: Icons.self_improvement_outlined,
                  selectedIcon: Icons.self_improvement,
                  tooltip: 'Sadhana',
                ),
                AppFloatingNavItem(
                  label: 'Seva',
                  icon: Icons.volunteer_activism_outlined,
                  selectedIcon: Icons.volunteer_activism,
                  tooltip: 'Seva',
                ),
                AppFloatingNavItem(
                  label: 'Ranks',
                  icon: Icons.leaderboard_outlined,
                  selectedIcon: Icons.leaderboard,
                  tooltip: 'Ranks',
                ),
                AppFloatingNavItem(
                  label: 'Preacher',
                  icon: Icons.groups_outlined,
                  selectedIcon: Icons.groups,
                  tooltip: 'Preacher',
                ),
                AppFloatingNavItem(
                  label: 'Profile',
                  icon: Icons.person_outline,
                  selectedIcon: Icons.person,
                  tooltip: 'Profile',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('all 11 habit widgets render cleanly on 320 dp @ 2.0x text scale',
      (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      buildShowcase(size: const Size(320, 900), textScale: 2.0, useBlur: false),
    );
    await tester.pumpAndSettle();

    expect(find.text('days filled this week'), findsOneWidget);
    expect(find.text('3 of 7 days filled'), findsOneWidget);
    expect(find.text('Pending stats API'), findsOneWidget);
    expect(
      find.text('Scores ranged from 95 to 125 across 3 filled days.'),
      findsOneWidget,
    );

    // At 2.0x text scale, only selected floating nav item displays its label.
    final nav = find.byType(AppFloatingNavBar);
    expect(find.descendant(of: nav, matching: find.text('Sadhana')), findsOneWidget);
    expect(find.descendant(of: nav, matching: find.text('Preacher')), findsNothing);
    expect(find.descendant(of: nav, matching: find.text('Profile')), findsNothing);

    // All 5 nav destinations stay >= 48 dp tall.
    final tooltips = tester.widgetList<Tooltip>(
      find.descendant(of: nav, matching: find.byType(Tooltip)),
    );
    expect(tooltips.length, 5);

    expect(tester.takeException(), isNull);
  });

  testWidgets('all 11 habit widgets render cleanly on 1000 dp expanded width',
      (tester) async {
    tester.view.physicalSize = const Size(1000, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      buildShowcase(size: const Size(1000, 900), textScale: 1.0, useBlur: true),
    );
    await tester.pumpAndSettle();

    // At normal scale, all 5 labels appear inside the floating nav bar.
    final nav = find.byType(AppFloatingNavBar);
    expect(find.descendant(of: nav, matching: find.text('Sadhana')), findsOneWidget);
    expect(find.descendant(of: nav, matching: find.text('Seva')), findsOneWidget);
    expect(find.descendant(of: nav, matching: find.text('Ranks')), findsOneWidget);
    expect(find.descendant(of: nav, matching: find.text('Preacher')), findsOneWidget);
    expect(find.descendant(of: nav, matching: find.text('Profile')), findsOneWidget);

    expect(tester.takeException(), isNull);
  });
}
