import 'package:material_ui/material_ui.dart';

/// Central Material 3 typography scale using locally bundled
/// **Plus Jakarta Sans** with **Noto Sans Devanagari** fallback for
/// Hindi/Marathi names and labels.
///
/// Screens must read styles from `Theme.of(context).textTheme` and never
/// hardcode font sizes. Body text is strictly >= 14 sp, and line heights
/// are tuned for readability across text scales up to 2.0.
abstract final class AppTextTheme {
  static const String primaryFontFamily = 'PlusJakartaSans';
  static const List<String> fallbackFontFamilies = <String>[
    'NotoSansDevanagari',
  ];

  static TextTheme build({
    required Color onSurface,
    required Color onSurfaceVariant,
  }) {
    TextStyle style({
      required double size,
      required double height,
      required FontWeight weight,
      double? letterSpacing,
      Color? color,
    }) {
      return TextStyle(
        fontFamily: primaryFontFamily,
        fontFamilyFallback: fallbackFontFamilies,
        fontSize: size,
        height: height,
        fontWeight: weight,
        letterSpacing: letterSpacing,
        color: color ?? onSurface,
      );
    }

    return TextTheme(
      // Hero numeric metrics (wrap in FittedBox(scaleDown) when in bounded tiles)
      displayLarge: style(
        size: 48,
        height: 1.05,
        weight: FontWeight.w700,
        letterSpacing: -1.0,
      ),
      displayMedium: style(
        size: 38,
        height: 1.1,
        weight: FontWeight.w700,
        letterSpacing: -0.75,
      ),
      displaySmall: style(
        size: 30,
        height: 1.15,
        weight: FontWeight.w700,
        letterSpacing: -0.4,
      ),
      headlineMedium: style(
        size: 26,
        height: 1.2,
        weight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
      headlineSmall: style(
        size: 22,
        height: 1.25,
        weight: FontWeight.w700,
        letterSpacing: -0.2,
      ),
      titleLarge: style(
        size: 20,
        height: 1.3,
        weight: FontWeight.w600,
        letterSpacing: -0.15,
      ),
      titleMedium: style(
        size: 16,
        height: 1.35,
        weight: FontWeight.w600,
      ),
      titleSmall: style(
        size: 14,
        height: 1.35,
        weight: FontWeight.w600,
      ),
      bodyLarge: style(
        size: 16,
        height: 1.45,
        weight: FontWeight.w400,
      ),
      bodyMedium: style(
        size: 14,
        height: 1.45,
        weight: FontWeight.w400,
      ),
      // Kept at 14 sp to honour the minimum readable body text policy.
      bodySmall: style(
        size: 14,
        height: 1.4,
        weight: FontWeight.w400,
        color: onSurfaceVariant,
      ),
      labelLarge: style(
        size: 15,
        height: 1.25,
        weight: FontWeight.w600,
        letterSpacing: 0.1,
      ),
      labelMedium: style(
        size: 13,
        height: 1.25,
        weight: FontWeight.w600,
        letterSpacing: 0.2,
      ),
      // Uppercase eyebrow tile label style (readable 12 sp minimum)
      labelSmall: style(
        size: 12,
        height: 1.25,
        weight: FontWeight.w600,
        letterSpacing: 0.8,
        color: onSurfaceVariant,
      ),
    );
  }
}
