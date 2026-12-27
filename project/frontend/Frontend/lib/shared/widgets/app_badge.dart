import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_tokens.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';

/// Small rounded pill badge used sparingly for calm positive feedback
/// (e.g., `"Well filled"`, `"On track"`).
class AppBadge extends StatelessWidget {
  const AppBadge({
    super.key,
    required this.label,
    this.icon,
    this.accent,
  });

  final String label;
  final IconData? icon;
  final AppAccentPair? accent;

  @override
  Widget build(BuildContext context) {
    final pair = accent ?? context.accentColors.yellow;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: pair.foreground,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xxs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 14,
                color: ThemeData.estimateBrightnessForColor(pair.foreground) ==
                        Brightness.dark
                    ? Colors.white
                    : Colors.black,
              ),
              const SizedBox(width: AppSpacing.xxs),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.textTheme.labelSmall?.copyWith(
                  letterSpacing: 0.2,
                  color: ThemeData.estimateBrightnessForColor(pair.foreground) ==
                          Brightness.dark
                      ? Colors.white
                      : Colors.black,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
