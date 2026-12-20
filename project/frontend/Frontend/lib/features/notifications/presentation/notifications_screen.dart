import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_tokens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../core/utils/responsive.dart';
import '../../../shared/widgets/widgets.dart';
import '../domain/notification_models.dart';
import 'notifications_controller.dart';

/// In-app notifications centre with live unread badge sync, mandatory alert
/// indicators, mark-read on tap, mark-all-read, pagination, and pull-to-refresh.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(notificationsControllerProvider);
    final controller = ref.read(notificationsControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (state.unreadCount > 0)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.xs),
              child: TextButton.icon(
                onPressed: state.isMutating
                    ? null
                    : () async {
                        final res = await controller.markAllAsRead();
                        if (!context.mounted) return;
                        if (res is NotificationSuccess<void>) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('All notifications marked as read.'),
                            ),
                          );
                        } else if (res is NotificationError<void>) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(res.failure.message)),
                          );
                        }
                      },
                icon: const Icon(Icons.done_all, size: 18),
                label: const Text('Mark all'),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: controller.refresh,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: ResponsiveConstrainedBox(
              maxWidth: AppBreakpoints.readableContentMaxWidth,
              child: _NotificationsBody(state: state),
            ),
          ),
        ),
      ),
    );
  }
}

class _NotificationsBody extends ConsumerWidget {
  const _NotificationsBody({required this.state});

  final NotificationsState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(notificationsControllerProvider.notifier);

    if (state.isLoading && state.items.isEmpty) {
      return const AppSkeletonList(
        itemCount: 4,
        itemHeight: 100,
        semanticLabel: 'Loading notifications',
      );
    }

    if (state.errorMessage != null && state.items.isEmpty) {
      return AppErrorState(
        message: state.errorMessage!,
        isOffline: state.isOffline,
        onRetry: controller.refresh,
      );
    }

    if (state.items.isEmpty) {
      return const AppEmptyState(
        icon: Icons.notifications_none_outlined,
        title: 'No notifications yet',
        message:
            'Offering window alerts, Sadhana lock reminders, and Seva updates will appear here.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.unreadCount > 0) ...[
          Text(
            '${state.unreadCount} unread notification${state.unreadCount == 1 ? '' : 's'}',
            style: context.textTheme.labelLarge?.copyWith(
              color: context.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: state.items.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
          itemBuilder: (context, index) => _NotificationCard(
            item: state.items[index],
          ),
        ),
        if (state.hasNextPage) ...[
          const SizedBox(height: AppSpacing.md),
          AppSecondaryButton(
            label: 'Load More',
            icon: Icons.expand_more,
            isLoading: state.isLoadingMore,
            onPressed: controller.loadMore,
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        Text(
          'Push notifications (FCM) registration is prepared behind '
          'NotificationRepository (/devices/fcm-token) for backend integration.',
          style: context.textTheme.bodySmall?.copyWith(
            color: context.colorScheme.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _NotificationCard extends ConsumerWidget {
  const _NotificationCard({required this.item});

  final NotificationItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;
    final isUnread = !item.read;

    final icon = switch (item.type) {
      'OFFERING_ALERT' => Icons.notifications_active_outlined,
      'SADHANA_DEADLINE' => Icons.lock_clock_outlined,
      'SEVA_COMPLETION' => Icons.task_alt_outlined,
      'SEVA_REMINDER' => Icons.volunteer_activism_outlined,
      _ => Icons.info_outline,
    };

    return Semantics(
      button: isUnread,
      label:
          '${isUnread ? 'Unread: ' : ''}${item.title}. ${item.mandatory ? 'Mandatory. ' : ''}${item.body}',
      child: Card(
        color: isUnread
            ? colorScheme.primaryContainer.withValues(alpha: 0.28)
            : null,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: isUnread
              ? () => ref
                  .read(notificationsControllerProvider.notifier)
                  .markAsRead(item.id)
              : null,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Icon(
                      icon,
                      size: 18,
                      color: isUnread
                          ? colorScheme.primary
                          : colorScheme.onSurfaceVariant,
                    ),
                    AppStatusChip(
                      label: item.readableType,
                      tone: isUnread ? AppStatusTone.info : AppStatusTone.neutral,
                    ),
                    if (item.mandatory)
                      const AppStatusChip(
                        label: 'Mandatory',
                        tone: AppStatusTone.warning,
                        icon: Icons.priority_high,
                      ),
                    if (isUnread)
                      const AppStatusChip(
                        label: 'Unread',
                        tone: AppStatusTone.info,
                        icon: Icons.mark_email_unread_outlined,
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  item.title,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: isUnread ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  item.body,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  AppDateTimeUtils.formatDateTimeIst(item.createdAt),
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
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
