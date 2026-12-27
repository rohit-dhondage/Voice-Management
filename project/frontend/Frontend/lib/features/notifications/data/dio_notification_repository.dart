import 'package:dio/dio.dart';

import '../../../core/network/api_response.dart';
import '../../../core/network/app_failure.dart';
import '../domain/notification_models.dart';
import 'notification_dtos.dart';
import 'notification_repository.dart';

/// Real Dio implementation matching Notifications & FCM endpoints in
/// `openapi.yaml` (v0.4.0).
class DioNotificationRepository implements NotificationRepository {
  DioNotificationRepository(this._dio);

  final Dio _dio;

  @override
  Future<NotificationResult<NotificationPage>> fetchNotifications({
    int page = 0,
    int size = 20,
  }) async {
    try {
      final safeSize = size.clamp(1, 100);
      final response = await _dio.get<Map<String, dynamic>>(
        '/notifications',
        queryParameters: <String, dynamic>{
          'page': page,
          'size': safeSize,
        },
      );
      final body = response.data;
      if (body == null) {
        return const NotificationError<NotificationPage>(
          ServerFailure(message: 'Empty response from notifications endpoint.'),
        );
      }
      final wrapped = ApiResponse<List<NotificationItem>>.fromJson(
        body,
        (raw) => (raw as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(NotificationItemDto.fromJson)
            .toList(growable: false),
      );
      final meta = wrapped.meta ??
          PaginationMeta(
            page: page,
            size: safeSize,
            totalElements: wrapped.data.length,
            totalPages: 1,
          );
      return NotificationSuccess<NotificationPage>(
        NotificationPage(items: wrapped.data, meta: meta),
      );
    } on DioException catch (err) {
      return NotificationError<NotificationPage>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const NotificationError<NotificationPage>(UnexpectedFailure());
    }
  }

  @override
  Future<NotificationResult<int>> fetchUnreadCount() async {
    try {
      final response =
          await _dio.get<Map<String, dynamic>>('/notifications/unread-count');
      final body = response.data;
      if (body == null) {
        return const NotificationError<int>(
          ServerFailure(message: 'Empty response from unread count endpoint.'),
        );
      }
      final wrapped = ApiResponse<int>.fromJson(
        body,
        (raw) => UnreadCountDto.fromJson(raw as Map<String, dynamic>),
      );
      return NotificationSuccess<int>(wrapped.data);
    } on DioException catch (err) {
      return NotificationError<int>(AppFailure.fromDioException(err));
    } catch (_) {
      return const NotificationError<int>(UnexpectedFailure());
    }
  }

  @override
  Future<NotificationResult<NotificationItem>> markAsRead(
    String notificationId,
  ) async {
    try {
      final response = await _dio.patch<Map<String, dynamic>>(
        '/notifications/$notificationId/read',
      );
      final body = response.data;
      if (body == null) {
        return const NotificationError<NotificationItem>(
          ServerFailure(message: 'Empty response from mark-as-read endpoint.'),
        );
      }
      final wrapped = ApiResponse<NotificationItem>.fromJson(
        body,
        (raw) => NotificationItemDto.fromJson(raw as Map<String, dynamic>),
      );
      return NotificationSuccess<NotificationItem>(wrapped.data);
    } on DioException catch (err) {
      return NotificationError<NotificationItem>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const NotificationError<NotificationItem>(UnexpectedFailure());
    }
  }

  @override
  Future<NotificationResult<void>> markAllAsRead() async {
    try {
      await _dio.patch<Map<String, dynamic>>('/notifications/read-all');
      return const NotificationSuccess<void>(null);
    } on DioException catch (err) {
      return NotificationError<void>(AppFailure.fromDioException(err));
    } catch (_) {
      return const NotificationError<void>(UnexpectedFailure());
    }
  }

  @override
  Future<NotificationResult<void>> registerFcmToken(
    FcmTokenRequestDto request,
  ) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        '/devices/fcm-token',
        data: request.toJson(),
      );
      return const NotificationSuccess<void>(null);
    } on DioException catch (err) {
      return NotificationError<void>(AppFailure.fromDioException(err));
    } catch (_) {
      return const NotificationError<void>(UnexpectedFailure());
    }
  }

  @override
  Future<NotificationResult<void>> deleteFcmToken(
    FcmTokenDeleteRequestDto request,
  ) async {
    try {
      await _dio.delete<void>(
        '/devices/fcm-token',
        data: request.toJson(),
      );
      return const NotificationSuccess<void>(null);
    } on DioException catch (err) {
      return NotificationError<void>(AppFailure.fromDioException(err));
    } catch (_) {
      return const NotificationError<void>(UnexpectedFailure());
    }
  }
}
