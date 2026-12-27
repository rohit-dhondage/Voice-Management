import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_env.dart';
import '../../../core/network/dio_client.dart';
import '../domain/notification_models.dart';
import 'dio_notification_repository.dart';
import 'mock_notification_repository.dart';
import 'notification_dtos.dart';

/// Repository contract matching the Notifications module in `openapi.yaml` (v0.4.0).
abstract interface class NotificationRepository {
  /// `GET /notifications`
  Future<NotificationResult<NotificationPage>> fetchNotifications({
    int page = 0,
    int size = 20,
  });

  /// `GET /notifications/unread-count`
  Future<NotificationResult<int>> fetchUnreadCount();

  /// `PATCH /notifications/{id}/read`
  Future<NotificationResult<NotificationItem>> markAsRead(
    String notificationId,
  );

  /// `PATCH /notifications/read-all`
  Future<NotificationResult<void>> markAllAsRead();

  /// `POST /devices/fcm-token`
  Future<NotificationResult<void>> registerFcmToken(
    FcmTokenRequestDto request,
  );

  /// `DELETE /devices/fcm-token`
  Future<NotificationResult<void>> deleteFcmToken(
    FcmTokenDeleteRequestDto request,
  );
}

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  if (AppEnv.useMock) {
    return MockNotificationRepository();
  }
  return DioNotificationRepository(ref.watch(dioProvider));
});
