import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/widgets.dart';
import '../constants/app_tokens.dart';
import '../theme/app_theme.dart';
import '../utils/responsive.dart';
import 'app_config_repository.dart';

/// Minimal full-screen gate shown when `GET /app/config` reports
/// `maintenanceMode: true`.
class MaintenanceScreen extends ConsumerWidget {
  const MaintenanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final configState = ref.watch(appConfigControllerProvider);
    final accents = context.accentColors;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ResponsiveConstrainedBox(
              maxWidth: AppBreakpoints.readableFormMaxWidth,
              child: AppBentoCard(
                accent: accents.orange,
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: AppStatusChip(
                        label: 'Maintenance',
                        tone: AppStatusTone.warning,
                        icon: Icons.build_outlined,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'We will be right back',
                      style: context.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      (configState.config?.maintenanceMessage != null &&
                              configState.config!.maintenanceMessage!
                                  .trim()
                                  .isNotEmpty)
                          ? configState.config!.maintenanceMessage!.trim()
                          : 'VOICE Sadhana Tracker is undergoing scheduled maintenance. '
                              'Please try again in a few minutes.',
                      style: context.textTheme.bodyMedium?.copyWith(
                        color: context.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (configState.errorMessage != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        configState.errorMessage!,
                        style: context.textTheme.bodySmall?.copyWith(
                          color: context.colorScheme.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    AppPrimaryButton(
                      label: 'Retry',
                      icon: Icons.refresh,
                      isLoading: configState.isLoading,
                      onPressed: () =>
                          ref.read(appConfigControllerProvider.notifier).load(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Minimal full-screen gate shown when the installed app version is below
/// `minimumAppVersion` from `GET /app/config`.
class UpdateRequiredScreen extends ConsumerWidget {
  const UpdateRequiredScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final configState = ref.watch(appConfigControllerProvider);
    final minVersion = configState.config?.minimumAppVersion ?? '';
    final currentVersion = configState.installedVersion ?? '';
    final accents = context.accentColors;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ResponsiveConstrainedBox(
              maxWidth: AppBreakpoints.readableFormMaxWidth,
              child: AppBentoCard(
                accent: accents.blue,
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: AppStatusChip(
                        label: 'Update Required',
                        tone: AppStatusTone.info,
                        icon: Icons.system_update_outlined,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Please update the app',
                      style: context.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'This version of VOICE Sadhana Tracker is no longer '
                      'supported. Update to version $minVersion or later to continue.',
                      style: context.textTheme.bodyMedium?.copyWith(
                        color: context.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (currentVersion.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Installed version: $currentVersion',
                        style: context.textTheme.bodySmall?.copyWith(
                          color: context.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    AppSecondaryButton(
                      label: 'Check Again',
                      icon: Icons.refresh,
                      isLoading: configState.isLoading,
                      onPressed: () =>
                          ref.read(appConfigControllerProvider.notifier).load(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
