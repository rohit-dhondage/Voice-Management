import 'package:flutter/widgets.dart';

import '../constants/app_tokens.dart';

/// Window size classes derived from available width, never device names.
enum AppWindowSize {
  /// `< 600 dp` (small/regular/large phones in portrait).
  compact,

  /// `600 - 840 dp` (foldables, landscape phones, small tablets).
  medium,

  /// `> 840 dp` (tablets, desktop/large landscape windows).
  expanded,
}

extension AppResponsiveContextX on BuildContext {
  Size get screenSize => MediaQuery.sizeOf(this);

  double get screenWidth => screenSize.width;

  AppWindowSize get windowSize => windowSizeForWidth(screenWidth);

  bool get isCompact => windowSize == AppWindowSize.compact;

  bool get isMedium => windowSize == AppWindowSize.medium;

  bool get isExpanded => windowSize == AppWindowSize.expanded;

  /// Horizontal screen margin following the 4/8 dp spacing scale.
  double get horizontalPadding => switch (windowSize) {
        AppWindowSize.compact => AppSpacing.md,
        AppWindowSize.medium => AppSpacing.lg,
        AppWindowSize.expanded => AppSpacing.xl,
      };
}

/// Maps any logical width in dp to its [AppWindowSize].
AppWindowSize windowSizeForWidth(double width) {
  if (width < AppBreakpoints.compactMax) {
    return AppWindowSize.compact;
  }
  if (width <= AppBreakpoints.mediumMax) {
    return AppWindowSize.medium;
  }
  return AppWindowSize.expanded;
}

/// Selects a layout widget based on available constraint width.
class ResponsiveLayout extends StatelessWidget {
  const ResponsiveLayout({
    super.key,
    required this.compact,
    this.medium,
    this.expanded,
  });

  final WidgetBuilder compact;
  final WidgetBuilder? medium;
  final WidgetBuilder? expanded;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = windowSizeForWidth(constraints.maxWidth);
        return switch (size) {
          AppWindowSize.expanded =>
            (expanded ?? medium ?? compact)(context),
          AppWindowSize.medium => (medium ?? compact)(context),
          AppWindowSize.compact => compact(context),
        };
      },
    );
  }
}

/// Constrains forms and lists to a readable max width and centres them on
/// medium and expanded screens so content never stretches edge to edge.
class ResponsiveConstrainedBox extends StatelessWidget {
  const ResponsiveConstrainedBox({
    super.key,
    required this.child,
    this.maxWidth = AppBreakpoints.readableContentMaxWidth,
    this.padding,
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final effectivePadding = padding ??
        EdgeInsets.symmetric(
          horizontal: context.horizontalPadding,
        );

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: effectivePadding,
          child: child,
        ),
      ),
    );
  }
}
