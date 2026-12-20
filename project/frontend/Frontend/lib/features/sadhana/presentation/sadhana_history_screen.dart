import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_tokens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../core/utils/responsive.dart';
import '../../../shared/widgets/widgets.dart';
import 'sadhana_controller.dart';

/// Paginated historical Sadhana entries screen with infinite scroll,
/// pull-to-refresh, loading skeletons, empty state, and error retry.
class SadhanaHistoryScreen extends ConsumerStatefulWidget {
  const SadhanaHistoryScreen({super.key});

  @override
  ConsumerState<SadhanaHistoryScreen> createState() =>
      _SadhanaHistoryScreenState();
}

class _SadhanaHistoryScreenState extends ConsumerState<SadhanaHistoryScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 200) {
      ref.read(sadhanaHistoryControllerProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(sadhanaHistoryControllerProvider);
    final controller = ref.read(sadhanaHistoryControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Sadhana History')),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: controller.loadInitial,
          child: state.isLoading && state.entries.isEmpty
              ? const SingleChildScrollView(
                  physics: AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.all(AppSpacing.md),
                  child: ResponsiveConstrainedBox(
                    child: AppSkeletonList(
                      itemCount: 6,
                      itemHeight: 80,
                      semanticLabel: 'Loading Sadhana history',
                    ),
                  ),
                )
              : state.errorMessage != null && state.entries.isEmpty
                  ? SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: AppErrorState(
                        message: state.errorMessage!,
                        isOffline: state.isOffline,
                        onRetry: controller.loadInitial,
                      ),
                    )
                  : state.entries.isEmpty
                      ? const SingleChildScrollView(
                          physics: AlwaysScrollableScrollPhysics(),
                          child: AppEmptyState(
                            icon: Icons.history_outlined,
                            title: 'No Sadhana history yet',
                            message:
                                'Your submitted daily Sadhana cards will appear here permanently.',
                          ),
                        )
                      : ListView.builder(
                          controller: _scrollController,
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.md,
                          ),
                          itemCount: state.entries.length + 1,
                          itemBuilder: (context, index) {
                            if (index == state.entries.length) {
                              return ResponsiveConstrainedBox(
                                child: Padding(
                                  padding: const EdgeInsets.all(AppSpacing.md),
                                  child: Center(
                                    child: state.isLoadingMore
                                        ? const CircularProgressIndicator()
                                        : Text(
                                            state.hasNextPage
                                                ? 'Scroll for more entries'
                                                : 'End of history',
                                            style: context.textTheme.bodySmall,
                                          ),
                                  ),
                                ),
                              );
                            }

                            final entry = state.entries[index];
                            return ResponsiveConstrainedBox(
                              child: Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppSpacing.sm,
                                ),
                                child: Card(
                                  child: Padding(
                                    padding:
                                        const EdgeInsets.all(AppSpacing.md),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                AppDateTimeUtils
                                                    .formatDayAndShortDate(
                                                  entry.entryDate,
                                                ),
                                                style: context
                                                    .textTheme.titleMedium,
                                              ),
                                              const SizedBox(
                                                height: AppSpacing.xxs,
                                              ),
                                              Text(
                                                'Score: ${entry.calculatedScore.toStringAsFixed(0)}',
                                                style: context
                                                    .textTheme.bodyMedium
                                                    ?.copyWith(
                                                  color: context
                                                      .colorScheme.primary,
                                                ),
                                              ),
                                              const SizedBox(
                                                height: AppSpacing.xxs,
                                              ),
                                              Text(
                                                'Submitted ${AppDateTimeUtils.formatDateTimeIst(entry.createdAt)}',
                                                style:
                                                    context.textTheme.bodySmall,
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: AppSpacing.xs),
                                        AppStatusChip(
                                          label:
                                              entry.locked ? 'Locked' : 'Open',
                                          tone: entry.locked
                                              ? AppStatusTone.warning
                                              : AppStatusTone.success,
                                          icon: entry.locked
                                              ? Icons.lock_outline
                                              : Icons.lock_open_outlined,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
        ),
      ),
    );
  }
}
