import 'dart:ui' show ImageFilter;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_tokens.dart';
import '../../core/theme/app_theme.dart';

/// Single destination inside [AppFloatingNavBar].
class AppFloatingNavItem {
  const AppFloatingNavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.tooltip,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final String tooltip;
}

/// Floating translucent pill-shaped bottom navigation bar.
///
/// Standards & safeguards:
/// - Maximum 5 destinations.
/// - Respects safe areas & gesture bar.
/// - Minimum `48 x 48 dp` tap target per destination with tooltips & `Semantics`.
/// - Uses `BackdropFilter` **only** when [useBlur] is `true` and system
///   reduce-motion is off; otherwise renders a flat translucent fallback so
///   low-end Android phones stay smooth.
/// - Gracefully degrades at large text scales (`>= 1.3`): only the **selected**
///   destination shows its text label to avoid clipping/overflow on `320 dp`.
class AppFloatingNavBar extends StatelessWidget {
  const AppFloatingNavBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    this.useBlur = true,
  }) : assert(items.length <= 5, 'Floating nav bar supports max 5 items.');

  final List<AppFloatingNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final bool useBlur;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final effectiveBlur = useBlur && !reduceMotion;

    final scaleFactor = MediaQuery.textScalerOf(context).scale(14) / 14;
    final compactLabelsOnly = scaleFactor >= 1.3;

    final pillBg = colorScheme.surfaceContainerHigh.withValues(
      alpha: effectiveBlur ? (isDark ? 0.80 : 0.86) : 0.96,
    );

    final rowContent = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xxs,
        vertical: AppSpacing.xxs,
      ),
      child: Row(
        children: List<Widget>.generate(items.length, (index) {
          final item = items[index];
          final selected = index == selectedIndex;
          final showLabel = !compactLabelsOnly || selected;

          return Expanded(
            flex: 1,
            child: Tooltip(
              message: item.tooltip,
              child: Semantics(
                button: true,
                selected: selected,
                label: item.label,
                excludeSemantics: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onSelected(index);
                  },
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: AppTouchTargets.minSize,
                      minHeight: AppTouchTargets.minSize,
                    ),
                    child: AnimatedContainer(
                      duration: reduceMotion
                          ? Duration.zero
                          : AppDurations.fast,
                      curve: Curves.easeOut,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xxs,
                        vertical: AppSpacing.xxs,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? colorScheme.primary.withValues(
                                alpha: isDark ? 0.14 : 0.10,
                              )
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(AppRadius.full),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            selected ? item.selectedIcon : item.icon,
                            size: 22,
                            color: selected
                                ? colorScheme.primary
                                : colorScheme.onSurfaceVariant,
                          ),
                          if (showLabel) ...[
                            const SizedBox(height: 2),
                            Text(
                              item.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: context.textTheme.labelSmall?.copyWith(
                                letterSpacing: 0.1,
                                color: selected
                                    ? colorScheme.onSurface
                                    : colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );

    final shell = DecoratedBox(
      decoration: BoxDecoration(
        color: pillBg,
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(
          color: colorScheme.outlineVariant,
          width: AppBorder.hairline,
        ),
      ),
      child: rowContent,
    );

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(
        AppSpacing.xs,
        0,
        AppSpacing.xs,
        AppGlass.navPillBottomInset,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: AppBreakpoints.readableFormMaxWidth,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.full),
          child: effectiveBlur
              ? BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: AppGlass.blurSigma,
                    sigmaY: AppGlass.blurSigma,
                  ),
                  child: shell,
                )
              : shell,
        ),
      ),
    );
  }
}
