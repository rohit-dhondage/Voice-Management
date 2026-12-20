import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/session/session_controller.dart';
import '../data/notification_repository.dart';
import '../domain/notification_models.dart';

class NotificationsState {
  const NotificationsState({
    this.items = const <NotificationItem>[],
    this.unreadCount = 0,
    this.page = 0,
    this.hasNextPage = false,
    this.isLoading = true,
    this.isLoadingMore = false,
    this.isMutating = false,
    this.errorMessage,
    this.isOffline = false,
  });

  final List<NotificationItem> items;
  final int unreadCount;
  final int page;
  final bool hasNextPage;
  final bool isLoading;
  final bool isLoadingMore;
  final bool isMutating;
  final String? errorMessage;
  final bool isOffline;

  NotificationsState copyWith({
    List<NotificationItem>? items,
    int? unreadCount,
    int? page,
    bool? hasNextPage,
    bool? isLoading,
    bool? isLoadingMore,
    bool? isMutating,
    String? errorMessage,
    bool clearError = false,
    bool? isOffline,
  }) {
    return NotificationsState(
      items: items ?? this.items,
      unreadCount: unreadCount ?? this.unreadCount,
      page: page ?? this.page,
      hasNextPage: hasNextPage ?? this.hasNextPage,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isMutating: isMutating ?? this.isMutating,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isOffline: isOffline ?? this.isOffline,
    );
  }
}

class NotificationsController extends Notifier<NotificationsState> {
  static const int _pageSize = 20;

  @override
  NotificationsState build() {
    Future<void>.microtask(load);
    return const NotificationsState();
  }

  NotificationRepository get _repo => ref.read(notificationRepositoryProvider);

  void _syncBadge(int count) {
    ref.read(unreadNotificationsCountProvider.notifier).setCount(count);
  }

  Future<void> load() async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      isOffline: false,
    );

    final results = await Future.wait<Object>([
      _repo.fetchNotifications(page: 0, size: _pageSize),
      _repo.fetchUnreadCount(),
    ]);
    final pageRes = results[0] as NotificationResult<NotificationPage>;
    final countRes = results[1] as NotificationResult<int>;

    switch (pageRes) {
      case NotificationSuccess(:final value):
        final count = switch (countRes) {
          NotificationSuccess(:final value) => value,
          NotificationError() => value.items.where((n) => !n.read).length,
        };
        _syncBadge(count);
        state = state.copyWith(
          items: value.items,
          unreadCount: count,
          page: value.meta.page,
          hasNextPage: value.meta.hasNextPage,
          isLoading: false,
        );
      case NotificationError(:final failure):
        state = state.copyWith(
          isLoading: false,
          errorMessage: failure.message,
          isOffline: failure.isOffline,
        );
    }
  }

  Future<void> refresh() => load();

  Future<void> loadMore() async {
    if (state.isLoading || state.isLoadingMore || !state.hasNextPage) return;
    state = state.copyWith(isLoadingMore: true);
    final res = await _repo.fetchNotifications(
      page: state.page + 1,
      size: _pageSize,
    );
    switch (res) {
      case NotificationSuccess(:final value):
        state = state.copyWith(
          items: <NotificationItem>[...state.items, ...value.items],
          page: value.meta.page,
          hasNextPage: value.meta.hasNextPage,
          isLoadingMore: false,
        );
      case NotificationError(:final failure):
        state = state.copyWith(
          isLoadingMore: false,
          errorMessage: failure.message,
          isOffline: failure.isOffline,
        );
    }
  }

  Future<NotificationResult<NotificationItem>> markAsRead(String id) async {
    final res = await _repo.markAsRead(id);
    if (res is NotificationSuccess<NotificationItem>) {
      final updatedList = [
        for (final item in state.items)
          if (item.id == id) res.value else item,
      ];
      final countRes = await _repo.fetchUnreadCount();
      final nextCount = switch (countRes) {
        NotificationSuccess(:final value) => value,
        NotificationError() => updatedList.where((n) => !n.read).length,
      };
      _syncBadge(nextCount);
      state = state.copyWith(
        items: updatedList,
        unreadCount: nextCount,
      );
    }
    return res;
  }

  Future<NotificationResult<void>> markAllAsRead() async {
    if (state.isMutating) {
      return const NotificationSuccess<void>(null);
    }
    state = state.copyWith(isMutating: true);
    final res = await _repo.markAllAsRead();
    if (res is NotificationSuccess<void>) {
      final updatedList = [
        for (final item in state.items) item.copyWith(read: true),
      ];
      _syncBadge(0);
      state = state.copyWith(
        items: updatedList,
        unreadCount: 0,
        isMutating: false,
      );
    } else {
      state = state.copyWith(isMutating: false);
    }
    return res;
  }
}

final notificationsControllerProvider =
    NotifierProvider<NotificationsController, NotificationsState>(
  NotificationsController.new,
);
