import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_tokens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/widgets.dart';
import '../data/centre_repository.dart';
import '../domain/centre_models.dart';

/// Shows a reusable modal bottom sheet displaying `CentreDetail` fetched from
/// `GET /centres/{id}`.
Future<void> showCentreDetailSheet({
  required BuildContext context,
  required WidgetRef ref,
  required String centreId,
}) {
  final future = ref.read(centreRepositoryProvider).fetchCentreById(centreId);
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    builder: (sheetCtx) => Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: FutureBuilder<CentreResult<CentreDetail>>(
        future: future,
        builder: (ctx, snap) {
          if (!snap.hasData) {
            return const AppSkeletonList(
              itemCount: 1,
              itemHeight: 88,
              semanticLabel: 'Loading centre details',
            );
          }
          final res = snap.data!;
          if (res is CentreError<CentreDetail>) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppErrorState(
                  message: res.failure.message,
                  isOffline: res.failure.isOffline,
                  onRetry: () => Navigator.of(sheetCtx).pop(),
                ),
                const SizedBox(height: AppSpacing.xs),
                AppSecondaryButton(
                  label: 'Close',
                  onPressed: () => Navigator.of(sheetCtx).pop(),
                ),
              ],
            );
          }
          final detail = (res as CentreSuccess<CentreDetail>).value;
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(detail.name, style: ctx.textTheme.titleLarge),
                  AppStatusChip(
                    label: detail.active ? 'Active' : 'Inactive',
                    tone: detail.active
                        ? AppStatusTone.success
                        : AppStatusTone.warning,
                    icon: detail.active
                        ? Icons.check_circle_outline
                        : Icons.pause_circle_outline,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              if (detail.city != null && detail.city!.trim().isNotEmpty) ...[
                Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 18,
                      color: ctx.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        detail.city!,
                        style: ctx.textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
              ],
              Text(
                'Centre ID: ${detail.id}',
                style: ctx.textTheme.bodySmall?.copyWith(
                  color: ctx.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppSecondaryButton(
                label: 'Close',
                onPressed: () => Navigator.of(sheetCtx).pop(),
              ),
            ],
          );
        },
      ),
    ),
  );
}
