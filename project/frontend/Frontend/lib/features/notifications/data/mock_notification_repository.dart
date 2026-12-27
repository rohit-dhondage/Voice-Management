import '../../../core/network/api_response.dart';
import '../../../core/network/app_failure.dart';
import '../../../core/network/problem_detail.dart';
import '../domain/notification_models.dart';
import 'notification_dtos.dart';
import 'notification_repository.dart';

/// Deterministic mock for in-app notifications including mandatory alerts,
/// offering notification windows, Sadhana lock deadlines, and Seva updates.
class MockNotificationRepository implements NotificationRepository {
  MockNotificationRepository({
    this.simulatedDelay = const Duration(milliseconds: 250),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    _seed();
  }

  final Duration simulatedDelay;
  final DateTime Function() _clock;
  final List<NotificationItem> _items = <NotificationItem>[];
  String? _registeredToken;

  void _seed() {
    final now = _clock().toUtc();
    _items.addAll(<NotificationItem>[
      NotificationItem(
        id: 'notif-1',
        title: 'Sadhana Week Lock Reminder',
        body:
            'Correction window closes Tuesday, 12:00 AM IST. Weekly scores lock permanently after the deadline.',
        type: 'SADHANA_DEADLINE',
        read: false,
        mandatory: true,
        createdAt: now.subtract(const Duration(minutes: 45)),
      ),
      NotificationItem(
        id: 'notif-2',
        title: 'Morning Offering Window Active',
        body:
            'Your Morning Offering Seva falls in the 5:00 AM – 10:00 AM IST window.',
        type: 'OFFERING_ALERT',
        read: false,
        mandatory: true,
        createdAt: now.subtract(const Duration(hours: 2)),
      ),
      NotificationItem(
        id: 'notif-3',
        title: 'Seva Completion Update',
        body:
            'IM rejected a previous Noon Offering report with a mandatory reason. Check Seva → Completion History.',
        type: 'SEVA_COMPLETION',
        read: false,
        mandatory: false,
        createdAt: now.subtract(const Duration(hours: 18)),
      ),
      NotificationItem(
        id: 'notif-4',
        title: 'Weekly Seva Request Reminder',
        body:
            'Active residents can submit weekly Seva preferences before roster allocation.',
        type: 'SEVA_REMINDER',
        read: true,
        mandatory: false,
        createdAt: now.subtract(const Duration(days: 2)),
      ),
      NotificationItem(
        id: 'notif-5',
        title: 'Previous Week Sadhana Locked',
        body:
            'Last week’s Sadhana scores are permanently locked and leaderboard rankings have updated.',
        type: 'SADHANA_DEADLINE',
        read: true,
        mandatory: false,
        createdAt: now.subtract(const Duration(days: 6)),
      ),
    ]);
  }

  Future<void> _delay() async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }
  }

  @override
  Future<NotificationResult<NotificationPage>> fetchNotifications({
    int page = 0,
    int size = 20,
  }) async {
    await _delay();
    final safeSize = size.clamp(1, 100);
    final total = _items.length;
    final totalPages = total == 0 ? 1 : ((total + safeSize - 1) ~/ safeSize);
    final start = (page * safeSize).clamp(0, total);
    final end = (start + safeSize).clamp(0, total);
    final slice = _items.sublist(start, end);

    return NotificationSuccess<NotificationPage>(
      NotificationPage(
        items: List<NotificationItem>.unmodifiable(slice),
        meta: PaginationMeta(
          page: page,
          size: safeSize,
          totalElements: total,
          totalPages: totalPages,
        ),
      ),
    );
  }

  @override
  Future<NotificationResult<int>> fetchUnreadCount() async {
    await _delay();
    final count = _items.where((n) => !n.read).length;
    return NotificationSuccess<int>(count);
  }

  @override
  Future<NotificationResult<NotificationItem>> markAsRead(
    String notificationId,
  ) async {
    await _delay();
    final idx = _items.indexWhere((n) => n.id == notificationId);
    if (idx == -1) {
      return NotificationError<NotificationItem>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Not Found',
            status: 404,
            detail: 'Notification not found.',
          ),
        ),
      );
    }
    final updated = _items[idx].copyWith(read: true);
    _items[idx] = updated;
    return NotificationSuccess<NotificationItem>(updated);
  }

  @override
  Future<NotificationResult<void>> markAllAsRead() async {
    await _delay();
    for (var i = 0; i < _items.length; i++) {
      if (!_items[i].read) {
        _items[i] = _items[i].copyWith(read: true);
      }
    }
    return const NotificationSuccess<void>(null);
  }

  @override
  Future<NotificationResult<void>> registerFcmToken(
    FcmTokenRequestDto request,
  ) async {
    await _delay();
    _registeredToken = request.token;
    return const NotificationSuccess<void>(null);
  }

  @override
  Future<NotificationResult<void>> deleteFcmToken(
    FcmTokenDeleteRequestDto request,
  ) async {
    await _delay();
    if (_registeredToken == request.token) {
      _registeredToken = null;
    }
    return const NotificationSuccess<void>(null);
  }
}
