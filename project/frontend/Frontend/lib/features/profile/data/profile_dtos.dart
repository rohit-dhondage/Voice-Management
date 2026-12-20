/// Matches `UpdateUserProfileRequest` in `openapi.yaml` (v0.2.0).
/// Only editable fields are allowed; protected fields are excluded.
class UpdateUserProfileRequestDto {
  const UpdateUserProfileRequestDto({
    this.fullName,
    this.email,
    this.profilePhotoUrl,
  });

  final String? fullName;
  final String? email;
  final String? profilePhotoUrl;

  Map<String, dynamic> toJson() => <String, dynamic>{
        if (fullName != null) 'fullName': fullName,
        if (email != null) 'email': email,
        if (profilePhotoUrl != null) 'profilePhotoUrl': profilePhotoUrl,
      };
}

/// Matches `MobileChangeRequest` in `openapi.yaml` (v0.2.0).
class MobileChangeRequestDto {
  const MobileChangeRequestDto({required this.newMobileNumber});

  final String newMobileNumber;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'newMobileNumber': newMobileNumber,
      };
}

/// Matches `MobileChangeVerifyRequest` in `openapi.yaml` (v0.2.0).
class MobileChangeVerifyRequestDto {
  const MobileChangeVerifyRequestDto({
    required this.newMobileNumber,
    required this.otp,
  });

  final String newMobileNumber;
  final String otp;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'newMobileNumber': newMobileNumber,
        'otp': otp,
      };
}

/// Matches `CounsellorChangeRequestCreate` in `openapi.yaml` (v0.2.0).
class CounsellorChangeRequestCreateDto {
  const CounsellorChangeRequestCreateDto({
    required this.requestedCounsellorId,
    this.reason,
  });

  final String requestedCounsellorId;
  final String? reason;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'requestedCounsellorId': requestedCounsellorId,
        if (reason != null && reason!.isNotEmpty) 'reason': reason,
      };
}

/// Matches `CentreTransferRequestCreate` (`x-proposed: true`) in `openapi.yaml` (v0.2.0).
class CentreTransferRequestCreateDto {
  const CentreTransferRequestCreateDto({
    required this.destinationCentreId,
    this.reason,
  });

  final String destinationCentreId;
  final String? reason;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'destinationCentreId': destinationCentreId,
        if (reason != null && reason!.isNotEmpty) 'reason': reason,
      };
}
