import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoPageTransitionsBuilder;
import 'package:material_ui/material_ui.dart';

import '../constants/app_tokens.dart';
import 'app_colors.dart';
import 'app_text_theme.dart';

/// Builds the shared Material 3 dark-first and light [ThemeData].
abstract final class AppTheme {
  static ThemeData get light => _buildTheme(
        colorScheme: const ColorScheme.light(
          primary: AppPalette.lightPrimary,
          onPrimary: AppPalette.lightOnPrimary,
          primaryContainer: AppPalette.lightPrimaryContainer,
          onPrimaryContainer: AppPalette.lightOnPrimaryContainer,
          secondary: AppPalette.lightSecondary,
          onSecondary: AppPalette.lightOnSecondary,
          secondaryContainer: AppPalette.lightSecondaryContainer,
          onSecondaryContainer: AppPalette.lightOnSecondaryContainer,
          tertiary: AppPalette.lightTertiary,
          onTertiary: AppPalette.lightOnTertiary,
          tertiaryContainer: AppPalette.lightTertiaryContainer,
          onTertiaryContainer: AppPalette.lightOnTertiaryContainer,
          error: AppPalette.lightError,
          onError: AppPalette.lightOnError,
          errorContainer: AppPalette.lightErrorContainer,
          onErrorContainer: AppPalette.lightOnErrorContainer,
          surface: AppPalette.lightSurface,
          onSurface: AppPalette.lightOnSurface,
          onSurfaceVariant: AppPalette.lightOnSurfaceVariant,
          outline: AppPalette.lightOutline,
          outlineVariant: AppPalette.lightOutlineVariant,
          surfaceContainerLowest: AppPalette.lightSurfaceContainerLowest,
          surfaceContainerLow: AppPalette.lightSurfaceContainerLow,
          surfaceContainer: AppPalette.lightSurfaceContainer,
          surfaceContainerHigh: AppPalette.lightSurfaceContainerHigh,
          surfaceContainerHighest: AppPalette.lightSurfaceContainerHighest,
        ),
        semanticColors: AppSemanticColors.light,
        accentColors: AppAccentColors.light,
      );

  static ThemeData get dark => _buildTheme(
        colorScheme: const ColorScheme.dark(
          primary: AppPalette.darkPrimary,
          onPrimary: AppPalette.darkOnPrimary,
          primaryContainer: AppPalette.darkPrimaryContainer,
          onPrimaryContainer: AppPalette.darkOnPrimaryContainer,
          secondary: AppPalette.darkSecondary,
          onSecondary: AppPalette.darkOnSecondary,
          secondaryContainer: AppPalette.darkSecondaryContainer,
          onSecondaryContainer: AppPalette.darkOnSecondaryContainer,
          tertiary: AppPalette.darkTertiary,
          onTertiary: AppPalette.darkOnTertiary,
          tertiaryContainer: AppPalette.darkTertiaryContainer,
          onTertiaryContainer: AppPalette.darkOnTertiaryContainer,
          error: AppPalette.darkError,
          onError: AppPalette.darkOnError,
          errorContainer: AppPalette.darkErrorContainer,
          onErrorContainer: AppPalette.darkOnErrorContainer,
          surface: AppPalette.darkSurface,
          onSurface: AppPalette.darkOnSurface,
          onSurfaceVariant: AppPalette.darkOnSurfaceVariant,
          outline: AppPalette.darkOutline,
          outlineVariant: AppPalette.darkOutlineVariant,
          surfaceContainerLowest: AppPalette.darkSurfaceContainerLowest,
          surfaceContainerLow: AppPalette.darkSurfaceContainerLow,
          surfaceContainer: AppPalette.darkSurfaceContainer,
          surfaceContainerHigh: AppPalette.darkSurfaceContainerHigh,
          surfaceContainerHighest: AppPalette.darkSurfaceContainerHighest,
        ),
        semanticColors: AppSemanticColors.dark,
        accentColors: AppAccentColors.dark,
      );

  static ThemeData _buildTheme({
    required ColorScheme colorScheme,
    required AppSemanticColors semanticColors,
    required AppAccentColors accentColors,
  }) {
    final textTheme = AppTextTheme.build(
      onSurface: colorScheme.onSurface,
      onSurfaceVariant: colorScheme.onSurfaceVariant,
    );

    final isDark = colorScheme.brightness == Brightness.dark;
    final inputBorderRadius = BorderRadius.circular(AppRadius.cardSm);
    final pillShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.full),
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: AppTextTheme.primaryFontFamily,
      colorScheme: colorScheme,
      textTheme: textTheme,
      scaffoldBackgroundColor: semanticColors.background,
      extensions: <ThemeExtension<dynamic>>[semanticColors, accentColors],
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: AppElevation.none,
        scrolledUnderElevation: AppElevation.none,
        backgroundColor: semanticColors.background,
        foregroundColor: colorScheme.onSurface,
        titleTextStyle: textTheme.headlineSmall,
      ),
      cardTheme: CardThemeData(
        elevation: AppElevation.none,
        color: colorScheme.surface,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(
            color: colorScheme.outlineVariant,
            width: AppBorder.hairline,
          ),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant,
        space: 1,
        thickness: AppBorder.hairline,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(
            AppTouchTargets.minSize,
            AppTouchTargets.minSize,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          shape: pillShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(
            AppTouchTargets.minSize,
            AppTouchTargets.minSize,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          shape: pillShape,
          side: BorderSide(
            color: colorScheme.outlineVariant,
            width: AppBorder.hairline,
          ),
          backgroundColor: colorScheme.surfaceContainerHigh,
          foregroundColor: colorScheme.onSurface,
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(
            AppTouchTargets.minSize,
            AppTouchTargets.minSize,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          shape: pillShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(
            AppTouchTargets.minSize,
            AppTouchTargets.minSize,
          ),
          backgroundColor: colorScheme.onSurface.withValues(
            alpha: isDark ? 0.08 : 0.05,
          ),
          shape: const CircleBorder(),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide(
          color: colorScheme.outlineVariant,
          width: AppBorder.hairline,
        ),
        backgroundColor: colorScheme.surfaceContainerHigh,
        selectedColor: colorScheme.primaryContainer,
        labelStyle: textTheme.labelMedium,
        secondaryLabelStyle: textTheme.labelMedium?.copyWith(
          color: colorScheme.onPrimaryContainer,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xxs,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerHigh,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        border: OutlineInputBorder(
          borderRadius: inputBorderRadius,
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: inputBorderRadius,
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: inputBorderRadius,
          borderSide: BorderSide(
            color: colorScheme.primary,
            width: AppBorder.focused,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: inputBorderRadius,
          borderSide: BorderSide(color: colorScheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: inputBorderRadius,
          borderSide: BorderSide(
            color: colorScheme.error,
            width: AppBorder.focused,
          ),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: inputBorderRadius,
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        errorMaxLines: 3,
        helperMaxLines: 3,
        hintStyle: textTheme.bodyLarge?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
        labelStyle: textTheme.bodyLarge?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
        errorStyle: textTheme.bodySmall?.copyWith(
          color: colorScheme.error,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.cardSm),
        ),
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: colorScheme.onInverseSurface,
        ),
        backgroundColor: colorScheme.inverseSurface,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colorScheme.surface,
        elevation: AppElevation.none,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.cardLg),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colorScheme.surface,
        elevation: AppElevation.none,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.cardLg),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colorScheme.surface,
        indicatorColor: colorScheme.primaryContainer,
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle?>((states) {
          final isSelected = states.contains(WidgetState.selected);
          return textTheme.labelMedium?.copyWith(
            color: isSelected
                ? colorScheme.onSurface
                : colorScheme.onSurfaceVariant,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: semanticColors.background,
        indicatorColor: colorScheme.primaryContainer,
        selectedIconTheme: IconThemeData(color: colorScheme.onPrimaryContainer),
        unselectedIconTheme: IconThemeData(color: colorScheme.onSurfaceVariant),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}

extension AppThemeContextX on BuildContext {
  ThemeData get theme => Theme.of(this);
  ColorScheme get colorScheme => Theme.of(this).colorScheme;
  TextTheme get textTheme => Theme.of(this).textTheme;
  AppSemanticColors get semanticColors =>
      Theme.of(this).extension<AppSemanticColors>() ??
      (Theme.of(this).brightness == Brightness.dark
          ? AppSemanticColors.dark
          : AppSemanticColors.light);
  AppAccentColors get accentColors =>
      Theme.of(this).extension<AppAccentColors>() ??
      (Theme.of(this).brightness == Brightness.dark
          ? AppAccentColors.dark
          : AppAccentColors.light);
}
