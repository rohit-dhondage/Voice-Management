import '../../../core/utils/date_time_utils.dart';
import '../domain/auth_models.dart';

/// Request DTO matching `OtpRequest` in `openapi.yaml` (v0.2.0).
class OtpRequestDto {
  const OtpRequestDto({
    required this.mobileNumber,
    required this.purpose,
  });

  final String mobileNumber;
  final OtpPurpose purpose;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'mobileNumber': mobileNumber,
        'purpose': purpose.apiValue,
      };
}

/// Response DTO matching `OtpRequestData` in `openapi.yaml` (v0.2.0).
class OtpRequestDataDto {
  const OtpRequestDataDto({
    required this.expiresAt,
    required this.resendAfterSeconds,
  });

  final DateTime expiresAt;
  final int resendAfterSeconds;

  factory OtpRequestDataDto.fromJson(Map<String, dynamic> json) {
    return OtpRequestDataDto(
      expiresAt: AppDateTimeUtils.parseUtcTimestamp(
        json['expiresAt'] as String,
      ),
      resendAfterSeconds: json['resendAfterSeconds'] as int? ?? 45,
    );
  }

  OtpRequestResult toDomain() => OtpRequestResult(
        expiresAt: expiresAt,
        resendAfterSeconds: resendAfterSeconds,
      );
}

/// Request DTO matching `OtpVerifyRequest` in `openapi.yaml` (v0.2.0).
class OtpVerifyRequestDto {
  const OtpVerifyRequestDto({
    required this.mobileNumber,
    required this.otp,
    required this.purpose,
  });

  final String mobileNumber;
  final String otp;
  final OtpPurpose purpose;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'mobileNumber': mobileNumber,
        'otp': otp,
        'purpose': purpose.apiValue,
      };
}

/// Response DTO matching `OtpVerifyData` in `openapi.yaml` (v0.2.0).
class OtpVerifyDataDto {
  const OtpVerifyDataDto({
    required this.verificationToken,
    required this.expiresAt,
  });

  final String verificationToken;
  final DateTime expiresAt;

  factory OtpVerifyDataDto.fromJson(Map<String, dynamic> json) {
    return OtpVerifyDataDto(
      verificationToken: json['verificationToken'] as String,
      expiresAt: AppDateTimeUtils.parseUtcTimestamp(
        json['expiresAt'] as String,
      ),
    );
  }

  OtpVerifyResult toDomain() => OtpVerifyResult(
        verificationToken: verificationToken,
        expiresAt: expiresAt,
      );
}

/// Request DTO matching `LoginRequest` in `openapi.yaml` (v0.2.0).
class LoginRequestDto {
  const LoginRequestDto({
    required this.mobileNumber,
    required this.verificationToken,
  });

  final String mobileNumber;
  final String verificationToken;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'mobileNumber': mobileNumber,
        'verificationToken': verificationToken,
      };
}

/// Request DTO matching `RefreshTokenRequest` in `openapi.yaml` (v0.2.0).
class RefreshTokenRequestDto {
  const RefreshTokenRequestDto({required this.refreshToken});

  final String refreshToken;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'refreshToken': refreshToken,
      };
}

/// Request DTO matching `LogoutRequest` in `openapi.yaml` (v0.2.0).
class LogoutRequestDto {
  const LogoutRequestDto({required this.refreshToken});

  final String refreshToken;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'refreshToken': refreshToken,
      };
}

/// Response DTO matching `AuthData` in `openapi.yaml` (v0.2.0).
class AuthDataDto {
  const AuthDataDto({
    required this.accessToken,
    required this.refreshToken,
    required this.tokenType,
    required this.expiresAt,
  });

  final String accessToken;
  final String refreshToken;
  final String tokenType;
  final DateTime expiresAt;

  factory AuthDataDto.fromJson(Map<String, dynamic> json) {
    return AuthDataDto(
      accessToken: json['accessToken'] as String,
      refreshToken: json['refreshToken'] as String,
      tokenType: json['tokenType'] as String? ?? 'Bearer',
      expiresAt: AppDateTimeUtils.parseUtcTimestamp(
        json['expiresAt'] as String,
      ),
    );
  }

  AuthTokens toDomain() => AuthTokens(
        accessToken: accessToken,
        refreshToken: refreshToken,
        tokenType: tokenType,
        expiresAt: expiresAt,
      );
}
