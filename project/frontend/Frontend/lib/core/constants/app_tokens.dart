/// Central design tokens for spacing, radii, elevation, durations,
/// touch targets, and responsive breakpoints.
///
/// Screens and widgets must read layout metrics from these tokens instead
/// of hardcoding arbitrary numbers.
abstract final class AppSpacing {
  static const double unit = 4;

  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
}

abstract final class AppRadius {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double full = 999;
}

abstract final class AppElevation {
  static const double none = 0;
  static const double low = 1;
  static const double medium = 3;
  static const double high = 6;
}

abstract final class AppDurations {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration standard = Duration(milliseconds: 220);
  static const Duration slow = Duration(milliseconds: 300);
  static const Duration shimmer = Duration(milliseconds: 1200);
}

abstract final class AppTouchTargets {
  /// Minimum interactive tap target per Material / accessibility guidelines.
  static const double minSize = 48;

  /// Minimum spacing between adjacent interactive targets.
  static const double minGap = 8;
}

abstract final class AppBreakpoints {
  /// Phones and narrow windows: `< 600 dp`.
  static const double compactMax = 600;

  /// Foldables, large phones in landscape, small tablets: `600 - 840 dp`.
  static const double mediumMax = 840;

  /// Readable max width for forms and single-column lists on wider screens.
  static const double readableFormMaxWidth = 600;
  static const double readableContentMaxWidth = 720;

  /// Maximum comfortable width for split/master-detail views.
  static const double expandedContentMaxWidth = 1200;
}
