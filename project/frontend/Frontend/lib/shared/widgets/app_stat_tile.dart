import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_tokens.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import 'app_bento_card.dart';

/// Compact bento statistic tile: icon + uppercase label + bold hero value +
/// optional subtitle / delta (only supplied when real data exists).
class AppStatTile extends StatelessWidget {
  const AppStatTile({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.subtitle,
    this.accent,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData? icon;

  /// Optional muted line beneath the value (e.g. `"of 7 days filled"` or
  /// `"Requires stats API"` placeholder). Never fabricate deltas here.
  final String? subtitle;

  final AppAccentPair? accent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;
    final valueColor = accent?.foreground ?? colorScheme.onSurface;

    return AppBentoCard(
      accent: accent,
      padding: const EdgeInsets.all(AppSpacing.md),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: accent?.foreground ?? colorScheme.onSurfaceVariant),
                const SizedBox(width: AppSpacing.xxs),
              ],
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  style: textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: textTheme.displaySmall?.copyWith(color: valueColor),
              maxLines: 1,
            ),
          ),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              subtitle!,
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              softWrap: true,
            ),
          ],
        ],
      ),
    );
  }
}
