// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_config_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_AppConfig _$AppConfigFromJson(Map<String, dynamic> json) => _AppConfig(
  serverTimeUtc: DateTime.parse(json['serverTimeUtc'] as String),
  minimumAppVersion: json['minimumAppVersion'] as String,
  maintenanceMode: json['maintenanceMode'] as bool,
  maintenanceMessage: json['maintenanceMessage'] as String?,
);

Map<String, dynamic> _$AppConfigToJson(_AppConfig instance) =>
    <String, dynamic>{
      'serverTimeUtc': instance.serverTimeUtc.toIso8601String(),
      'minimumAppVersion': instance.minimumAppVersion,
      'maintenanceMode': instance.maintenanceMode,
      'maintenanceMessage': instance.maintenanceMessage,
    };
