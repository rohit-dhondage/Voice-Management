import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_tokens.dart';
import '../../core/theme/app_theme.dart';
import 'app_button.dart';

/// Human-readable error/offline view with an optional Retry action.
///
/// Never pass raw exceptions, stack traces, or JSON to [message].
class AppErrorState extends StatelessWidget {
  const AppErrorState({
    super.key,
    required this.message,
    this.title,
    this.onRetry,
    this.retryLabel = 'Retry',
    this.isRetrying = false,
    this.isOffline = false,
  });

  final String message;
  final String? title;
  final VoidCallback? onRetry;
  final String retryLabel;
  final bool isRetrying;
  final bool isOffline;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semanticColors = context.semanticColors;
    final textTheme = context.textTheme;

    final effectiveTitle =
        title ?? (isOffline ? 'You appear to be offline' : 'Something went wrong');
    final icon = isOffline ? Icons.wifi_off_outlined : Icons.error_outline;
    final badgeBg = isOffline
        ? semanticColors.warningContainer
        : colorScheme.errorContainer;
    final badgeFg = isOffline
        ? semanticColors.onWarningContainer
        : colorScheme.onErrorContainer;

    return Semantics(
      liveRegion: true,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppBreakpoints.readableFormMaxWidth,
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: badgeBg,
                    shape: BoxShape.circle,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Icon(icon, size: 32, color: badgeFg),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  effectiveTitle,
                  style: textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  message,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (onRetry != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  AppPrimaryButton(
                    label: retryLabel,
                    onPressed: onRetry,
                    isLoading: isRetrying,
                    icon: Icons.refresh,
                    expand: false,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
