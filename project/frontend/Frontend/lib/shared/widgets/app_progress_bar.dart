import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_tokens.dart';
import '../../core/theme/app_theme.dart';

/// Slim rounded progress bar with semantic label.
class AppProgressBar extends StatelessWidget {
  const AppProgressBar({
    super.key,
    required this.progress,
    this.color,
    this.height = 8,
    this.semanticLabel,
  });

  /// Value clamped between `0.0` and `1.0`.
  final double progress;
  final Color? color;
  final double height;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final clamped = progress.clamp(0.0, 1.0);
    final fillColor = color ?? context.accentColors.blue.foreground;
    final trackColor = context.colorScheme.surfaceContainerHighest;

    return Semantics(
      label: semanticLabel ?? 'Progress ${(clamped * 100).round()} percent',
      value: '${(clamped * 100).round()}%',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.full),
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: ColoredBox(
            color: trackColor,
            child: Align(
              alignment: Alignment.centerLeft,
              child: AnimatedFractionallySizedBox(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : AppDurations.standard,
                curve: Curves.easeOutCubic,
                widthFactor: clamped,
                child: ColoredBox(color: fillColor),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
