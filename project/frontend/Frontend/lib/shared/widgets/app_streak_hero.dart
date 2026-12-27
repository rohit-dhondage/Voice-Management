import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_tokens.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';

/// Hero metric display showing a huge bold number with a small icon and label
/// beneath/beside it (e.g., `"days filled"` or `"streak days"`).
///
/// Supports `value: null` to display an honest `"—"` placeholder when backend
/// data is not yet available (e.g. `TODO(API-PROPOSAL-1)`).
class AppStreakHero extends StatelessWidget {
  const AppStreakHero({
    super.key,
    required this.value,
    required this.label,
    this.icon = Icons.local_fire_department_rounded,
    this.accent,
    this.caption,
  });

  final int? value;
  final String label;
  final IconData icon;
  final AppAccentPair? accent;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;
    final pair = accent ?? context.accentColors.pink;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    Widget buildNumber(int? val) {
      final text = val == null ? '—' : '$val';
      return FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          text,
          style: textTheme.displayLarge?.copyWith(color: colorScheme.onSurface),
          maxLines: 1,
        ),
      );
    }

    return Semantics(
      label: value == null
          ? '$label: pending data'
          : '$value $label${caption != null ? '. $caption' : ''}',
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (value == null || reduceMotion)
                  buildNumber(value)
                else
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: value!.toDouble()),
                    duration: AppDurations.slow,
                    curve: Curves.easeOutCubic,
                    builder: (_, animated, _) => buildNumber(animated.round()),
                  ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  label,
                  style: textTheme.titleMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                if (caption != null && caption!.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    caption!,
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          DecoratedBox(
            decoration: BoxDecoration(
              color: pair.tint,
              shape: BoxShape.circle,
              border: Border.all(
                color: pair.foreground.withValues(alpha: 0.3),
                width: AppBorder.hairline,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Icon(icon, size: 32, color: pair.foreground),
            ),
          ),
        ],
      ),
    );
  }
}
