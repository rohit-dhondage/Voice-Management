import '../../../core/network/app_failure.dart';
import '../../../core/network/api_response.dart';

/// Matches `NotificationData` in `openapi.yaml` (v0.2.0).
class NotificationItem {
  const NotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.read,
    required this.mandatory,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String body;
  final String type;
  final bool read;
  final bool mandatory;
  final DateTime createdAt;

  String get readableType => switch (type) {
        'OFFERING_ALERT' => 'Offering Alert',
        'SADHANA_DEADLINE' => 'Sadhana Deadline',
        'SEVA_COMPLETION' => 'Seva Verification',
        'SEVA_REMINDER' => 'Seva Reminder',
        'REGISTRATION_UPDATE' => 'Registration',
        _ => type.replaceAll('_', ' '),
      };

  NotificationItem copyWith({bool? read}) {
    return NotificationItem(
      id: id,
      title: title,
      body: body,
      type: type,
      read: read ?? this.read,
      mandatory: mandatory,
      createdAt: createdAt,
    );
  }
}

/// Paginated notifications response.
class NotificationPage {
  const NotificationPage({
    required this.items,
    required this.meta,
  });

  final List<NotificationItem> items;
  final PaginationMeta meta;
}

/// Matches `FcmTokenRequest.platform` enum in `openapi.yaml` (v0.2.0).
enum DevicePlatform {
  android('ANDROID'),
  ios('IOS'),
  web('WEB');

  const DevicePlatform(this.apiValue);

  final String apiValue;
}

sealed class NotificationResult<T> {
  const NotificationResult();
}

final class NotificationSuccess<T> extends NotificationResult<T> {
  const NotificationSuccess(this.value);

  final T value;
}

final class NotificationError<T> extends NotificationResult<T> {
  const NotificationError(this.failure);

  final AppFailure failure;
}
