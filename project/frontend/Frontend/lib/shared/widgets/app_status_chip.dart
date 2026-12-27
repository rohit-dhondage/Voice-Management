import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_tokens.dart';
import '../../core/theme/app_theme.dart';

/// Semantic tones for status chips.
///
/// Meaning is ALWAYS paired with an icon and text label — never colour alone.
enum AppStatusTone {
  neutral,
  info,
  success,
  warning,
  error,
}

class AppStatusChip extends StatelessWidget {
  const AppStatusChip({
    super.key,
    required this.label,
    required this.tone,
    this.icon,
    this.semanticLabel,
  });

  final String label;
  final AppStatusTone tone;
  final IconData? icon;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semanticColors = context.semanticColors;
    final textTheme = context.textTheme;

    final (backgroundColor, foregroundColor, borderColor, defaultIcon) =
        switch (tone) {
      AppStatusTone.neutral => (
          semanticColors.neutralContainer,
          semanticColors.onNeutralContainer,
          colorScheme.outlineVariant,
          Icons.circle_outlined,
        ),
      AppStatusTone.info => (
          semanticColors.infoContainer,
          semanticColors.onInfoContainer,
          semanticColors.info.withValues(alpha: 0.35),
          Icons.info_outline,
        ),
      AppStatusTone.success => (
          semanticColors.successContainer,
          semanticColors.onSuccessContainer,
          semanticColors.success.withValues(alpha: 0.35),
          Icons.check_circle_outline,
        ),
      AppStatusTone.warning => (
          semanticColors.warningContainer,
          semanticColors.onWarningContainer,
          semanticColors.warning.withValues(alpha: 0.35),
          Icons.schedule_outlined,
        ),
      AppStatusTone.error => (
          colorScheme.errorContainer,
          colorScheme.onErrorContainer,
          colorScheme.error.withValues(alpha: 0.35),
          Icons.error_outline,
        ),
    };

    return Semantics(
      label: semanticLabel ?? 'Status: $label',
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(AppRadius.full),
            border: Border.all(
              color: borderColor,
              width: AppBorder.hairline,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xxs,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon ?? defaultIcon,
                  size: 16,
                  color: foregroundColor,
                ),
                const SizedBox(width: AppSpacing.xxs),
                Flexible(
                  child: Text(
                    label,
                    style: textTheme.labelMedium?.copyWith(
                      color: foregroundColor,
                    ),
                    softWrap: true,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
