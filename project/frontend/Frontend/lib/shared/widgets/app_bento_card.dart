import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_tokens.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';

/// Rounded bento card with subtle `1 dp` border, zero shadow, and an optional
/// low-opacity gradient tint driven by a category [AppAccentPair].
class AppBentoCard extends StatelessWidget {
  const AppBentoCard({
    super.key,
    required this.child,
    this.accent,
    this.radius = AppRadius.card,
    this.padding = const EdgeInsets.all(AppSpacing.cardPadding),
    this.onTap,
    this.borderColor,
    this.semanticLabel,
  });

  final Widget child;
  final AppAccentPair? accent;
  final double radius;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? borderColor;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final baseSurface = colorScheme.surface;
    final effectiveBorder = borderColor ??
        (accent != null
            ? accent!.foreground.withValues(alpha: 0.24)
            : colorScheme.outlineVariant);

    final decoration = BoxDecoration(
      color: accent == null ? baseSurface : null,
      gradient: accent != null
          ? LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                Color.alphaBlend(accent!.tint, baseSurface),
                baseSurface,
              ],
            )
          : null,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: effectiveBorder,
        width: AppBorder.hairline,
      ),
    );

    final content = Padding(padding: padding, child: child);
    final inner = Material(
      type: MaterialType.transparency,
      child: onTap != null
          ? InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(radius),
              child: content,
            )
          : content,
    );

    final card = DecoratedBox(
      decoration: decoration,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: inner,
      ),
    );

    if (semanticLabel == null) return card;
    return Semantics(
      label: semanticLabel,
      button: onTap != null,
      child: card,
    );
  }
}
