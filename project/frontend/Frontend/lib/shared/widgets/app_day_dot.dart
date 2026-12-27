import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_tokens.dart';
import '../../core/theme/app_theme.dart';

/// Circular day indicator for week strips and month streak calendars.
///
/// - Completed day: solid accent fill with a check mark (never colour alone).
/// - Today: subtle outer ring highlight (works both filled and unfilled).
/// - Upcoming / unfilled day: subtle surface circle with day number.
class AppDayDot extends StatelessWidget {
  const AppDayDot({
    super.key,
    required this.dayNumber,
    required this.isCompleted,
    this.isToday = false,
    this.isSelected = false,
    this.isInCurrentMonth = true,
    this.accentColor,
    this.size = 34,
    this.markerIcon,
    this.markerColor,
    this.onTap,
    this.semanticLabel,
  });

  final int dayNumber;
  final bool isCompleted;
  final bool isToday;
  final bool isSelected;
  final bool isInCurrentMonth;
  final Color? accentColor;
  final double size;
  final IconData? markerIcon;
  final Color? markerColor;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final fillAccent = accentColor ?? context.accentColors.green.foreground;
    final onFill =
        ThemeData.estimateBrightnessForColor(fillAccent) == Brightness.dark
            ? Colors.white
            : Colors.black;

    final bgColor = isCompleted
        ? fillAccent
        : (isSelected
            ? colorScheme.primary.withValues(alpha: 0.18)
            : (isInCurrentMonth
                ? colorScheme.surfaceContainerHigh
                : Colors.transparent));

    final ringColor = isSelected
        ? colorScheme.primary
        : (isToday
            ? colorScheme.primary
            : (isCompleted
                ? fillAccent
                : (isInCurrentMonth
                    ? colorScheme.outlineVariant
                    : Colors.transparent)));

    final labelStyle = context.textTheme.labelMedium?.copyWith(
      color: isCompleted
          ? onFill
          : (isInCurrentMonth
              ? ((isToday || isSelected)
                  ? colorScheme.onSurface
                  : colorScheme.onSurfaceVariant)
              : colorScheme.onSurfaceVariant.withValues(alpha: 0.4)),
    );

    final dot = AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : AppDurations.fast,
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: bgColor,
        border: Border.all(
          color: ringColor,
          width: (isToday || isSelected) ? 2.5 : AppBorder.hairline,
        ),
      ),
      alignment: Alignment.center,
      child: isCompleted
          ? Icon(Icons.check_rounded, size: size * 0.56, color: onFill)
          : Padding(
              padding: const EdgeInsets.all(2),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '$dayNumber',
                  style: labelStyle,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                ),
              ),
            ),
    );

    final content = markerIcon != null
        ? Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              dot,
              const SizedBox(height: 2),
              Icon(
                markerIcon,
                size: 11,
                color: markerColor ?? colorScheme.onSurfaceVariant,
              ),
            ],
          )
        : dot;

    final wrapped = onTap != null
        ? InkResponse(
            onTap: onTap,
            radius: AppTouchTargets.minSize / 2,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: AppTouchTargets.minSize,
                minHeight: AppTouchTargets.minSize,
              ),
              child: Center(child: content),
            ),
          )
        : content;

    return Semantics(
      button: onTap != null,
      selected: isSelected,
      label: semanticLabel ??
          'Day $dayNumber'
              '${isToday ? ', today' : ''}'
              '${isCompleted ? ', filled' : ', not filled'}',
      excludeSemantics: true,
      child: wrapped,
    );
  }
}
