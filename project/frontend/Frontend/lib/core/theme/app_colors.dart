import 'package:material_ui/material_ui.dart';

/// Single source of truth for ALL colour tokens (dark-first placeholder palette).
///
/// Swap hex values in this file only — no screen or widget should hardcode
/// colour values.
///
/// Contrast rules:
/// - All normal text/background pairs target WCAG AA (>= 4.5:1).
/// - All large text, UI borders, and graphic indicators target >= 3:1.
/// - Category accents are kept strictly separate from semantic status colours.
abstract final class AppPalette {
  // ---------------------------------------------------------------------------
  // DARK-FIRST NEUTRAL BASE (primary look)
  // ---------------------------------------------------------------------------
  static const Color darkBackground = Color(0xFF0B0B0F); // near-black, not #000
  static const Color darkSurface = Color(0xFF16161B);
  static const Color darkSurfaceContainerLowest = Color(0xFF0E0E13);
  static const Color darkSurfaceContainerLow = Color(0xFF131318);
  static const Color darkSurfaceContainer = Color(0xFF191920);
  static const Color darkSurfaceContainerHigh = Color(0xFF1C1C22);
  static const Color darkSurfaceContainerHighest = Color(0xFF25252E);

  static const Color darkOnSurface = Color(0xFFF4F5F7);
  static const Color darkOnSurfaceVariant = Color(0xFFB4B9C6);
  static const Color darkOutline = Color(0xFF4F5464);
  static const Color darkOutlineVariant = Color(0xFF272732);

  // High-contrast monochrome primary CTA on dark (white pill, dark text)
  static const Color darkPrimary = Color(0xFFFFFFFF);
  static const Color darkOnPrimary = Color(0xFF0B0B0F);
  static const Color darkPrimaryContainer = Color(0xFF262A36);
  static const Color darkOnPrimaryContainer = Color(0xFFF4F5F7);

  static const Color darkSecondary = Color(0xFF7CB8FF);
  static const Color darkOnSecondary = Color(0xFF061B33);
  static const Color darkSecondaryContainer = Color(0xFF12253A);
  static const Color darkOnSecondaryContainer = Color(0xFFD6E9FF);

  static const Color darkTertiary = Color(0xFFC4A1FF);
  static const Color darkOnTertiary = Color(0xFF22103E);
  static const Color darkTertiaryContainer = Color(0xFF251A38);
  static const Color darkOnTertiaryContainer = Color(0xFFEBDFFF);

  // Semantic status tokens (separate from category accents)
  static const Color darkError = Color(0xFFFF8F8A);
  static const Color darkOnError = Color(0xFF3E0B0A);
  static const Color darkErrorContainer = Color(0xFF331719);
  static const Color darkOnErrorContainer = Color(0xFFFFCFCB);

  static const Color darkSuccess = Color(0xFF6BE09D);
  static const Color darkOnSuccess = Color(0xFF082E18);
  static const Color darkSuccessContainer = Color(0xFF12281D);
  static const Color darkOnSuccessContainer = Color(0xFFC7F5D9);

  static const Color darkWarning = Color(0xFFFFC971);
  static const Color darkOnWarning = Color(0xFF362000);
  static const Color darkWarningContainer = Color(0xFF2F2312);
  static const Color darkOnWarningContainer = Color(0xFFFFE5B8);

  static const Color darkInfo = Color(0xFF7CC2FF);
  static const Color darkOnInfo = Color(0xFF07233B);
  static const Color darkInfoContainer = Color(0xFF112336);
  static const Color darkOnInfoContainer = Color(0xFFCDE7FF);

  static const Color darkNeutralContainer = Color(0xFF23232C);
  static const Color darkOnNeutralContainer = Color(0xFFE4E7EE);

  static const Color darkSkeletonBase = Color(0xFF1B1B22);
  static const Color darkSkeletonHighlight = Color(0xFF272731);

  // ---------------------------------------------------------------------------
  // MATCHING LIGHT THEME BASE
  // ---------------------------------------------------------------------------
  static const Color lightBackground = Color(0xFFF5F5F8);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color lightSurfaceContainerLow = Color(0xFFF0F1F5);
  static const Color lightSurfaceContainer = Color(0xFFECEEF3);
  static const Color lightSurfaceContainerHigh = Color(0xFFE5E7EE);
  static const Color lightSurfaceContainerHighest = Color(0xFFDCDEE7);

  static const Color lightOnSurface = Color(0xFF111318);
  static const Color lightOnSurfaceVariant = Color(0xFF525866);
  static const Color lightOutline = Color(0xFF787F8F);
  static const Color lightOutlineVariant = Color(0xFFE1E3EB);

  // High-contrast monochrome primary CTA on light (near-black pill, white text)
  static const Color lightPrimary = Color(0xFF111318);
  static const Color lightOnPrimary = Color(0xFFFFFFFF);
  static const Color lightPrimaryContainer = Color(0xFFE7E9F0);
  static const Color lightOnPrimaryContainer = Color(0xFF111318);

  static const Color lightSecondary = Color(0xFF145CA8);
  static const Color lightOnSecondary = Color(0xFFFFFFFF);
  static const Color lightSecondaryContainer = Color(0xFFE1EEFF);
  static const Color lightOnSecondaryContainer = Color(0xFF0A2E57);

  static const Color lightTertiary = Color(0xFF6238A8);
  static const Color lightOnTertiary = Color(0xFFFFFFFF);
  static const Color lightTertiaryContainer = Color(0xFFEFE6FF);
  static const Color lightOnTertiaryContainer = Color(0xFF2B1252);

  // Semantic status tokens (separate from category accents)
  static const Color lightError = Color(0xFFB3261E);
  static const Color lightOnError = Color(0xFFFFFFFF);
  static const Color lightErrorContainer = Color(0xFFFCE6E4);
  static const Color lightOnErrorContainer = Color(0xFF4A0E0B);

  static const Color lightSuccess = Color(0xFF176B3A);
  static const Color lightOnSuccess = Color(0xFFFFFFFF);
  static const Color lightSuccessContainer = Color(0xFFE1F5E8);
  static const Color lightOnSuccessContainer = Color(0xFF0B3A1E);

  static const Color lightWarning = Color(0xFF8A4B00);
  static const Color lightOnWarning = Color(0xFFFFFFFF);
  static const Color lightWarningContainer = Color(0xFFFFF1D9);
  static const Color lightOnWarningContainer = Color(0xFF482600);

  static const Color lightInfo = Color(0xFF0F5C96);
  static const Color lightOnInfo = Color(0xFFFFFFFF);
  static const Color lightInfoContainer = Color(0xFFE2F1FC);
  static const Color lightOnInfoContainer = Color(0xFF093252);

  static const Color lightNeutralContainer = Color(0xFFECEEF3);
  static const Color lightOnNeutralContainer = Color(0xFF2B303B);

  static const Color lightSkeletonBase = Color(0xFFE6E8EF);
  static const Color lightSkeletonHighlight = Color(0xFFF2F3F7);

  // ---------------------------------------------------------------------------
  // CATEGORY ACCENTS (6 placeholder hues — swap freely here)
  // ---------------------------------------------------------------------------
  // Dark accents (tuned bright enough for >= 4.5:1 on #16161B)
  static const Color darkAccentOrange = Color(0xFFFF9A62);
  static const Color darkAccentOrangeTint = Color(0x28FF7E3B);

  static const Color darkAccentBlue = Color(0xFF5FB0FF);
  static const Color darkAccentBlueTint = Color(0x282994FF);

  static const Color darkAccentPurple = Color(0xFFB799FF);
  static const Color darkAccentPurpleTint = Color(0x288C61FF);

  static const Color darkAccentPink = Color(0xFFFF7AA2);
  static const Color darkAccentPinkTint = Color(0x28FF4F87);

  static const Color darkAccentGreen = Color(0xFF4ED98E);
  static const Color darkAccentGreenTint = Color(0x2829BF71);

  static const Color darkAccentYellow = Color(0xFFF7CE5B);
  static const Color darkAccentYellowTint = Color(0x28EBB728);

  // Light accents (tuned darker enough for >= 4.5:1 on #FFFFFF)
  static const Color lightAccentOrange = Color(0xFFBF4A10);
  static const Color lightAccentOrangeTint = Color(0x18F06420);

  static const Color lightAccentBlue = Color(0xFF0D5DB8);
  static const Color lightAccentBlueTint = Color(0x161E78E0);

  static const Color lightAccentPurple = Color(0xFF6735B8);
  static const Color lightAccentPurpleTint = Color(0x167E4CE0);

  static const Color lightAccentPink = Color(0xFFB8245B);
  static const Color lightAccentPinkTint = Color(0x16E03A76);

  static const Color lightAccentGreen = Color(0xFF15703E);
  static const Color lightAccentGreenTint = Color(0x181E9C57);

  static const Color lightAccentYellow = Color(0xFF8C6200);
  static const Color lightAccentYellowTint = Color(0x1CE0A300);
}

/// Pair of foreground accent and soft low-opacity card background tint.
@immutable
class AppAccentPair {
  const AppAccentPair({
    required this.foreground,
    required this.tint,
  });

  final Color foreground;
  final Color tint;

  static AppAccentPair lerp(AppAccentPair a, AppAccentPair b, double t) {
    return AppAccentPair(
      foreground: Color.lerp(a.foreground, b.foreground, t)!,
      tint: Color.lerp(a.tint, b.tint, t)!,
    );
  }
}

/// Category accent colours & Sadhana group accent lookup.
///
/// Access via `context.accentColors`.
@immutable
class AppAccentColors extends ThemeExtension<AppAccentColors> {
  const AppAccentColors({
    required this.orange,
    required this.blue,
    required this.purple,
    required this.pink,
    required this.green,
    required this.yellow,
  });

  final AppAccentPair orange;
  final AppAccentPair blue;
  final AppAccentPair purple;
  final AppAccentPair pink;
  final AppAccentPair green;
  final AppAccentPair yellow;

  /// One consistent accent per Sadhana group everywhere it appears.
  AppAccentPair forGroup(String groupName) {
    final lower = groupName.toLowerCase();
    if (lower.contains('nakula')) return blue;
    if (lower.contains('arjuna')) return orange;
    if (lower.contains('bhima')) return purple;
    if (lower.contains('yudhishtir') || lower.contains('yuddhisthir')) {
      return green;
    }
    return blue;
  }

  static const AppAccentColors dark = AppAccentColors(
    orange: AppAccentPair(
      foreground: AppPalette.darkAccentOrange,
      tint: AppPalette.darkAccentOrangeTint,
    ),
    blue: AppAccentPair(
      foreground: AppPalette.darkAccentBlue,
      tint: AppPalette.darkAccentBlueTint,
    ),
    purple: AppAccentPair(
      foreground: AppPalette.darkAccentPurple,
      tint: AppPalette.darkAccentPurpleTint,
    ),
    pink: AppAccentPair(
      foreground: AppPalette.darkAccentPink,
      tint: AppPalette.darkAccentPinkTint,
    ),
    green: AppAccentPair(
      foreground: AppPalette.darkAccentGreen,
      tint: AppPalette.darkAccentGreenTint,
    ),
    yellow: AppAccentPair(
      foreground: AppPalette.darkAccentYellow,
      tint: AppPalette.darkAccentYellowTint,
    ),
  );

  static const AppAccentColors light = AppAccentColors(
    orange: AppAccentPair(
      foreground: AppPalette.lightAccentOrange,
      tint: AppPalette.lightAccentOrangeTint,
    ),
    blue: AppAccentPair(
      foreground: AppPalette.lightAccentBlue,
      tint: AppPalette.lightAccentBlueTint,
    ),
    purple: AppAccentPair(
      foreground: AppPalette.lightAccentPurple,
      tint: AppPalette.lightAccentPurpleTint,
    ),
    pink: AppAccentPair(
      foreground: AppPalette.lightAccentPink,
      tint: AppPalette.lightAccentPinkTint,
    ),
    green: AppAccentPair(
      foreground: AppPalette.lightAccentGreen,
      tint: AppPalette.lightAccentGreenTint,
    ),
    yellow: AppAccentPair(
      foreground: AppPalette.lightAccentYellow,
      tint: AppPalette.lightAccentYellowTint,
    ),
  );

  @override
  AppAccentColors copyWith({
    AppAccentPair? orange,
    AppAccentPair? blue,
    AppAccentPair? purple,
    AppAccentPair? pink,
    AppAccentPair? green,
    AppAccentPair? yellow,
  }) {
    return AppAccentColors(
      orange: orange ?? this.orange,
      blue: blue ?? this.blue,
      purple: purple ?? this.purple,
      pink: pink ?? this.pink,
      green: green ?? this.green,
      yellow: yellow ?? this.yellow,
    );
  }

  @override
  AppAccentColors lerp(ThemeExtension<AppAccentColors>? other, double t) {
    if (other is! AppAccentColors) return this;
    return AppAccentColors(
      orange: AppAccentPair.lerp(orange, other.orange, t),
      blue: AppAccentPair.lerp(blue, other.blue, t),
      purple: AppAccentPair.lerp(purple, other.purple, t),
      pink: AppAccentPair.lerp(pink, other.pink, t),
      green: AppAccentPair.lerp(green, other.green, t),
      yellow: AppAccentPair.lerp(yellow, other.yellow, t),
    );
  }
}

/// Semantic colour tokens extending Material 3's [ColorScheme].
///
/// Access via `context.semanticColors` (defined in `app_theme.dart`).
@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.background,
    required this.success,
    required this.onSuccess,
    required this.successContainer,
    required this.onSuccessContainer,
    required this.warning,
    required this.onWarning,
    required this.warningContainer,
    required this.onWarningContainer,
    required this.info,
    required this.onInfo,
    required this.infoContainer,
    required this.onInfoContainer,
    required this.neutralContainer,
    required this.onNeutralContainer,
    required this.skeletonBase,
    required this.skeletonHighlight,
  });

  final Color background;
  final Color success;
  final Color onSuccess;
  final Color successContainer;
  final Color onSuccessContainer;
  final Color warning;
  final Color onWarning;
  final Color warningContainer;
  final Color onWarningContainer;
  final Color info;
  final Color onInfo;
  final Color infoContainer;
  final Color onInfoContainer;
  final Color neutralContainer;
  final Color onNeutralContainer;
  final Color skeletonBase;
  final Color skeletonHighlight;

  static const AppSemanticColors light = AppSemanticColors(
    background: AppPalette.lightBackground,
    success: AppPalette.lightSuccess,
    onSuccess: AppPalette.lightOnSuccess,
    successContainer: AppPalette.lightSuccessContainer,
    onSuccessContainer: AppPalette.lightOnSuccessContainer,
    warning: AppPalette.lightWarning,
    onWarning: AppPalette.lightOnWarning,
    warningContainer: AppPalette.lightWarningContainer,
    onWarningContainer: AppPalette.lightOnWarningContainer,
    info: AppPalette.lightInfo,
    onInfo: AppPalette.lightOnInfo,
    infoContainer: AppPalette.lightInfoContainer,
    onInfoContainer: AppPalette.lightOnInfoContainer,
    neutralContainer: AppPalette.lightNeutralContainer,
    onNeutralContainer: AppPalette.lightOnNeutralContainer,
    skeletonBase: AppPalette.lightSkeletonBase,
    skeletonHighlight: AppPalette.lightSkeletonHighlight,
  );

  static const AppSemanticColors dark = AppSemanticColors(
    background: AppPalette.darkBackground,
    success: AppPalette.darkSuccess,
    onSuccess: AppPalette.darkOnSuccess,
    successContainer: AppPalette.darkSuccessContainer,
    onSuccessContainer: AppPalette.darkOnSuccessContainer,
    warning: AppPalette.darkWarning,
    onWarning: AppPalette.darkOnWarning,
    warningContainer: AppPalette.darkWarningContainer,
    onWarningContainer: AppPalette.darkOnWarningContainer,
    info: AppPalette.darkInfo,
    onInfo: AppPalette.darkOnInfo,
    infoContainer: AppPalette.darkInfoContainer,
    onInfoContainer: AppPalette.darkOnInfoContainer,
    neutralContainer: AppPalette.darkNeutralContainer,
    onNeutralContainer: AppPalette.darkOnNeutralContainer,
    skeletonBase: AppPalette.darkSkeletonBase,
    skeletonHighlight: AppPalette.darkSkeletonHighlight,
  );

  @override
  AppSemanticColors copyWith({
    Color? background,
    Color? success,
    Color? onSuccess,
    Color? successContainer,
    Color? onSuccessContainer,
    Color? warning,
    Color? onWarning,
    Color? warningContainer,
    Color? onWarningContainer,
    Color? info,
    Color? onInfo,
    Color? infoContainer,
    Color? onInfoContainer,
    Color? neutralContainer,
    Color? onNeutralContainer,
    Color? skeletonBase,
    Color? skeletonHighlight,
  }) {
    return AppSemanticColors(
      background: background ?? this.background,
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
      successContainer: successContainer ?? this.successContainer,
      onSuccessContainer: onSuccessContainer ?? this.onSuccessContainer,
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      warningContainer: warningContainer ?? this.warningContainer,
      onWarningContainer: onWarningContainer ?? this.onWarningContainer,
      info: info ?? this.info,
      onInfo: onInfo ?? this.onInfo,
      infoContainer: infoContainer ?? this.infoContainer,
      onInfoContainer: onInfoContainer ?? this.onInfoContainer,
      neutralContainer: neutralContainer ?? this.neutralContainer,
      onNeutralContainer: onNeutralContainer ?? this.onNeutralContainer,
      skeletonBase: skeletonBase ?? this.skeletonBase,
      skeletonHighlight: skeletonHighlight ?? this.skeletonHighlight,
    );
  }

  @override
  AppSemanticColors lerp(ThemeExtension<AppSemanticColors>? other, double t) {
    if (other is! AppSemanticColors) {
      return this;
    }
    return AppSemanticColors(
      background: Color.lerp(background, other.background, t)!,
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      successContainer:
          Color.lerp(successContainer, other.successContainer, t)!,
      onSuccessContainer:
          Color.lerp(onSuccessContainer, other.onSuccessContainer, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      onWarning: Color.lerp(onWarning, other.onWarning, t)!,
      warningContainer:
          Color.lerp(warningContainer, other.warningContainer, t)!,
      onWarningContainer:
          Color.lerp(onWarningContainer, other.onWarningContainer, t)!,
      info: Color.lerp(info, other.info, t)!,
      onInfo: Color.lerp(onInfo, other.onInfo, t)!,
      infoContainer: Color.lerp(infoContainer, other.infoContainer, t)!,
      onInfoContainer: Color.lerp(onInfoContainer, other.onInfoContainer, t)!,
      neutralContainer:
          Color.lerp(neutralContainer, other.neutralContainer, t)!,
      onNeutralContainer:
          Color.lerp(onNeutralContainer, other.onNeutralContainer, t)!,
      skeletonBase: Color.lerp(skeletonBase, other.skeletonBase, t)!,
      skeletonHighlight:
          Color.lerp(skeletonHighlight, other.skeletonHighlight, t)!,
    );
  }
}
