import '../domain/notification_models.dart';

/// Matches `FcmTokenRequest` in `openapi.yaml` (v0.2.0).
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

/// Matches `FcmTokenDeleteRequest` in `openapi.yaml` (v0.2.0).
class FcmTokenDeleteRequestDto {
  const FcmTokenDeleteRequestDto({required this.token});

  final String token;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'token': token,
      };
}
