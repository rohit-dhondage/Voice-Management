// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ApiUserProfile _$ApiUserProfileFromJson(Map<String, dynamic> json) =>
    _ApiUserProfile(
      id: json['id'] as String,
      uniqueId: json['uniqueId'] as String,
      fullName: json['fullName'] as String,
      email: json['email'] as String?,
      mobileNumber: json['mobileNumber'] as String,
      role: json['role'] as String,
      isIm: json['isIm'] as bool? ?? false,
      isCentreHead: json['isCentreHead'] as bool? ?? false,
      onBreak: json['onBreak'] as bool? ?? false,
      dailySadhanaReminderEnabled:
          json['dailySadhanaReminderEnabled'] as bool? ?? true,
      centre: json['centre'] == null
          ? null
          : CentreSummary.fromJson(json['centre'] as Map<String, dynamic>),
      group: json['group'] == null
          ? null
          : GroupSummary.fromJson(json['group'] as Map<String, dynamic>),
      counsellor: json['counsellor'] == null
          ? null
          : CounsellorSummary.fromJson(
              json['counsellor'] as Map<String, dynamic>,
            ),
      residenceStatus: json['residenceStatus'] as String,
      accountStatus: json['accountStatus'] as String,
      rejectionReason: json['rejectionReason'] as String?,
      profilePhotoUrl: json['profilePhotoUrl'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );

Map<String, dynamic> _$ApiUserProfileToJson(_ApiUserProfile instance) =>
    <String, dynamic>{
      'id': instance.id,
      'uniqueId': instance.uniqueId,
      'fullName': instance.fullName,
      'email': instance.email,
      'mobileNumber': instance.mobileNumber,
      'role': instance.role,
      'isIm': instance.isIm,
      'isCentreHead': instance.isCentreHead,
      'onBreak': instance.onBreak,
      'dailySadhanaReminderEnabled': instance.dailySadhanaReminderEnabled,
      'centre': instance.centre,
      'group': instance.group,
      'counsellor': instance.counsellor,
      'residenceStatus': instance.residenceStatus,
      'accountStatus': instance.accountStatus,
      'rejectionReason': instance.rejectionReason,
      'profilePhotoUrl': instance.profilePhotoUrl,
      'createdAt': instance.createdAt.toIso8601String(),
    };

_NotificationSettingsPayload _$NotificationSettingsPayloadFromJson(
  Map<String, dynamic> json,
) => _NotificationSettingsPayload(
  dailySadhanaReminderEnabled: json['dailySadhanaReminderEnabled'] as bool,
);

Map<String, dynamic> _$NotificationSettingsPayloadToJson(
  _NotificationSettingsPayload instance,
) => <String, dynamic>{
  'dailySadhanaReminderEnabled': instance.dailySadhanaReminderEnabled,
};
