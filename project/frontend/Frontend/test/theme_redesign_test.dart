import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadhna_tracker/core/session/session_controller.dart';
import 'package:sadhna_tracker/core/theme/app_colors.dart';
import 'package:sadhna_tracker/core/theme/app_text_theme.dart';
import 'package:sadhna_tracker/core/theme/app_theme.dart';
import 'package:sadhna_tracker/core/theme/theme_mode_provider.dart';
import 'package:sadhna_tracker/features/sadhana/data/mock_sadhna_repository.dart';
import 'package:sadhna_tracker/features/sadhana/data/sadhana_repository.dart';
import 'package:sadhna_tracker/features/sadhana/presentation/sadhana_entry_screen.dart';
import 'package:sadhna_tracker/features/sadhana/presentation/sadhana_history_screen.dart';
import 'package:sadhna_tracker/features/sadhana/presentation/sadhana_home_screen.dart';

void main() {
  group('Step 2 dark-first theme & typography rules', () {
    test('defaults to dark only when no stored theme preference exists', () {
      final noStored = ProviderContainer();
      addTearDown(noStored.dispose);
      expect(noStored.read(themeModeProvider), ThemeMode.dark);

      final storedLight = ProviderContainer(
        overrides: [storedThemeModeProvider.overrideWithValue(ThemeMode.light)],
      );
      addTearDown(storedLight.dispose);
      expect(storedLight.read(themeModeProvider), ThemeMode.light);

      final storedSystem = ProviderContainer(
        overrides: [
          storedThemeModeProvider.overrideWithValue(ThemeMode.system),
        ],
      );
      addTearDown(storedSystem.dispose);
      expect(storedSystem.read(themeModeProvider), ThemeMode.system);
    });

    test('configures PlusJakartaSans + NotoSansDevanagari fallback & group accents',
        () {
      final dark = AppTheme.dark;
      final light = AppTheme.light;

      expect(
        dark.textTheme.bodyMedium?.fontFamily,
        AppTextTheme.primaryFontFamily,
      );
      expect(
        dark.textTheme.bodyMedium?.fontFamilyFallback,
        contains('NotoSansDevanagari'),
      );
      expect(dark.scaffoldBackgroundColor, AppPalette.darkBackground);
      expect(light.scaffoldBackgroundColor, AppPalette.lightBackground);

      final darkAccents = dark.extension<AppAccentColors>()!;
      expect(darkAccents.forGroup('Nakula'), darkAccents.blue);
      expect(darkAccents.forGroup('Arjuna'), darkAccents.orange);
      expect(darkAccents.forGroup('Bhima'), darkAccents.purple);
      expect(darkAccents.forGroup('Yudhishtir'), darkAccents.green);
    });

    testWidgets(
      'renders SadhanaHomeScreen cleanly in dark mode on 320 dp @ 2.0x and 1000 dp',
      (tester) async {
        for (final size in <Size>[const Size(320, 740), const Size(1000, 800)]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;

          final container = ProviderContainer(
            overrides: [
              sadhanaRepositoryProvider.overrideWithValue(
                MockSadhanaRepository(simulatedDelay: Duration.zero),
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
                darkTheme: AppTheme.dark,
                themeMode: ThemeMode.dark,
                home: MediaQuery(
                  data: MediaQueryData(
                    size: size,
                    textScaler: size.width <= 320
                        ? const TextScaler.linear(2.0)
                        : TextScaler.noScaling,
                  ),
                  child: const Scaffold(body: SadhanaHomeScreen()),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
        }
        addTearDown(tester.view.reset);
      },
    );
    testWidgets(
      'renders SadhanaEntryScreen cleanly in dark mode on 320 dp @ 2.0x',
      (tester) async {
        tester.view.physicalSize = const Size(320, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final container = ProviderContainer(
          overrides: [
            sadhanaRepositoryProvider.overrideWithValue(
              MockSadhanaRepository(simulatedDelay: Duration.zero),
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
              darkTheme: AppTheme.dark,
              themeMode: ThemeMode.dark,
              home: MediaQuery(
                data: const MediaQueryData(
                  size: Size(320, 740),
                  textScaler: TextScaler.linear(2.0),
                ),
                child: SadhanaEntryScreen(entryDate: DateTime(2026, 12, 21)),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Body'), findsOneWidget);
        expect(find.text('Soul'), findsOneWidget);
        expect(find.text('Studies & Cleanliness'), findsOneWidget);
        expect(find.text('Save Correction'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
    testWidgets(
      'renders SadhanaHistoryScreen cleanly in dark mode on 320 dp @ 2.0x',
      (tester) async {
        tester.view.physicalSize = const Size(320, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final container = ProviderContainer(
          overrides: [
            sadhanaRepositoryProvider.overrideWithValue(
              MockSadhanaRepository(simulatedDelay: Duration.zero),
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
              darkTheme: AppTheme.dark,
              themeMode: ThemeMode.dark,
              home: const MediaQuery(
                data: MediaQueryData(
                  size: Size(320, 900),
                  textScaler: TextScaler.linear(2.0),
                ),
                child: SadhanaHistoryScreen(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('LOADED ENTRIES'), findsOneWidget);
        expect(find.text('BEST STREAK'), findsOneWidget);
        expect(find.text('Activity Heatmap'), findsOneWidget);
        expect(find.text('Score Trend'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
