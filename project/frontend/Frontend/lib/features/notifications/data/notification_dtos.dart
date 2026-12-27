import '../../../core/utils/date_time_utils.dart';
import '../domain/notification_models.dart';

/// Parses `NotificationData` from `openapi.yaml` (v0.4.0).
abstract final class NotificationItemDto {
  static NotificationItem fromJson(Map<String, dynamic> json) {
    return NotificationItem(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      type: json['type'] as String? ?? 'GENERAL',
      read: json['read'] as bool? ?? false,
      mandatory: json['mandatory'] as bool? ?? false,
      createdAt: AppDateTimeUtils.parseUtcTimestamp(
        json['createdAt'] as String,
      ),
    );
  }
}

/// Parses `UnreadCountData` from `openapi.yaml` (v0.4.0).
abstract final class UnreadCountDto {
  static int fromJson(Map<String, dynamic> json) {
    return (json['unreadCount'] as num?)?.toInt() ?? 0;
  }
}

/// Matches `FcmTokenRequest` in `openapi.yaml` (v0.4.0).
class FcmTokenRequestDto {
  const FcmTokenRequestDto({
    required this.token,
    required this.platform,
  });

  final String token;
  final DevicePlatform platform;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'token': token,
        'platform': platform.apiValue,
      };
}

/// Matches `FcmTokenDeleteRequest` in `openapi.yaml` (v0.4.0).
class FcmTokenDeleteRequestDto {
  const FcmTokenDeleteRequestDto({required this.token});

  final String token;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'token': token,
      };
}
