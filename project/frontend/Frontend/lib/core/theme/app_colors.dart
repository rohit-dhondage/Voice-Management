import 'package:material_ui/material_ui.dart';

/// Single source of truth for ALL colour tokens (PLACEHOLDER palette).
///
/// The final brand palette is not yet decided. Swap hex values in this file
/// only — no screen or widget should hardcode colour values.
///
/// All text/background pairs are selected to meet WCAG AA contrast
/// (>= 4.5:1 for normal text, >= 3:1 for large text and UI components)
/// in both light and dark modes.
abstract final class AppPalette {
  // Light placeholder tokens
  static const Color lightPrimary = Color(0xFF2B4C7E);
  static const Color lightOnPrimary = Color(0xFFFFFFFF);
  static const Color lightPrimaryContainer = Color(0xFFDDE7F5);
  static const Color lightOnPrimaryContainer = Color(0xFF122645);

  static const Color lightSecondary = Color(0xFF4E6254);
  static const Color lightOnSecondary = Color(0xFFFFFFFF);
  static const Color lightSecondaryContainer = Color(0xFFDFECE2);
  static const Color lightOnSecondaryContainer = Color(0xFF162B1C);

  static const Color lightTertiary = Color(0xFF6B536D);
  static const Color lightOnTertiary = Color(0xFFFFFFFF);
  static const Color lightTertiaryContainer = Color(0xFFF0E1F2);
  static const Color lightOnTertiaryContainer = Color(0xFF2A182B);

  static const Color lightBackground = Color(0xFFF7F8FA);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color lightSurfaceContainerLow = Color(0xFFF4F6F9);
  static const Color lightSurfaceContainer = Color(0xFFECEFF4);
  static const Color lightSurfaceContainerHigh = Color(0xFFE5E9F0);
  static const Color lightSurfaceContainerHighest = Color(0xFFDCE1EA);

  static const Color lightOnSurface = Color(0xFF1A1C1E);
  static const Color lightOnSurfaceVariant = Color(0xFF535860);
  static const Color lightOutline = Color(0xFF707680);
  static const Color lightOutlineVariant = Color(0xFFD5D9E0);

  static const Color lightError = Color(0xFFB3261E);
  static const Color lightOnError = Color(0xFFFFFFFF);
  static const Color lightErrorContainer = Color(0xFFF9DEDC);
  static const Color lightOnErrorContainer = Color(0xFF410E0B);

  static const Color lightSuccess = Color(0xFF1E6B3A);
  static const Color lightOnSuccess = Color(0xFFFFFFFF);
  static const Color lightSuccessContainer = Color(0xFFE0F2E6);
  static const Color lightOnSuccessContainer = Color(0xFF0E3B1E);

  static const Color lightWarning = Color(0xFF8A4F00);
  static const Color lightOnWarning = Color(0xFFFFFFFF);
  static const Color lightWarningContainer = Color(0xFFFDF0DC);
  static const Color lightOnWarningContainer = Color(0xFF4A2900);

  static const Color lightInfo = Color(0xFF145A8A);
  static const Color lightOnInfo = Color(0xFFFFFFFF);
  static const Color lightInfoContainer = Color(0xFFE0EFF9);
  static const Color lightOnInfoContainer = Color(0xFF0B3452);

  static const Color lightNeutralContainer = Color(0xFFECEEF2);
  static const Color lightOnNeutralContainer = Color(0xFF2B2F36);

  static const Color lightSkeletonBase = Color(0xFFE6E9EE);
  static const Color lightSkeletonHighlight = Color(0xFFF3F5F8);

  // Dark placeholder tokens
  static const Color darkPrimary = Color(0xFF9FC0F2);
  static const Color darkOnPrimary = Color(0xFF0E2447);
  static const Color darkPrimaryContainer = Color(0xFF1E3A63);
  static const Color darkOnPrimaryContainer = Color(0xFFDDE7F5);

  static const Color darkSecondary = Color(0xFFA8C4B0);
  static const Color darkOnSecondary = Color(0xFF1B2E21);
  static const Color darkSecondaryContainer = Color(0xFF314738);
  static const Color darkOnSecondaryContainer = Color(0xFFDFECE2);

  static const Color darkTertiary = Color(0xFFD5B7D8);
  static const Color darkOnTertiary = Color(0xFF3A233D);
  static const Color darkTertiaryContainer = Color(0xFF523B54);
  static const Color darkOnTertiaryContainer = Color(0xFFF0E1F2);

  static const Color darkBackground = Color(0xFF101216);
  static const Color darkSurface = Color(0xFF16191F);
  static const Color darkSurfaceContainerLowest = Color(0xFF0C0E12);
  static const Color darkSurfaceContainerLow = Color(0xFF1B1F26);
  static const Color darkSurfaceContainer = Color(0xFF21262E);
  static const Color darkSurfaceContainerHigh = Color(0xFF2A303A);
  static const Color darkSurfaceContainerHighest = Color(0xFF343B46);

  static const Color darkOnSurface = Color(0xFFECEFF4);
  static const Color darkOnSurfaceVariant = Color(0xFFB6BCC6);
  static const Color darkOutline = Color(0xFF8C939E);
  static const Color darkOutlineVariant = Color(0xFF3C434F);

  static const Color darkError = Color(0xFFF2B8B5);
  static const Color darkOnError = Color(0xFF601410);
  static const Color darkErrorContainer = Color(0xFF8C1D18);
  static const Color darkOnErrorContainer = Color(0xFFF9DEDC);

  static const Color darkSuccess = Color(0xFF90D5A6);
  static const Color darkOnSuccess = Color(0xFF0D381B);
  static const Color darkSuccessContainer = Color(0xFF163822);
  static const Color darkOnSuccessContainer = Color(0xFFBCE8C8);

  static const Color darkWarning = Color(0xFFF5C478);
  static const Color darkOnWarning = Color(0xFF442600);
  static const Color darkWarningContainer = Color(0xFF3D280C);
  static const Color darkOnWarningContainer = Color(0xFFFCE0B0);

  static const Color darkInfo = Color(0xFF93C9F2);
  static const Color darkOnInfo = Color(0xFF082E4C);
  static const Color darkInfoContainer = Color(0xFF13314A);
  static const Color darkOnInfoContainer = Color(0xFFC6E3FA);

  static const Color darkNeutralContainer = Color(0xFF2A303A);
  static const Color darkOnNeutralContainer = Color(0xFFE1E5EC);

  static const Color darkSkeletonBase = Color(0xFF242933);
  static const Color darkSkeletonHighlight = Color(0xFF323845);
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
