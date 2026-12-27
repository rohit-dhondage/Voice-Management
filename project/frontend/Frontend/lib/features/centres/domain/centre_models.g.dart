// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'centre_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_CentreSummary _$CentreSummaryFromJson(Map<String, dynamic> json) =>
    _CentreSummary(
      id: json['id'] as String,
      name: json['name'] as String,
      hasActiveHeadPreacher: json['hasActiveHeadPreacher'] as bool?,
    );

Map<String, dynamic> _$CentreSummaryToJson(_CentreSummary instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'hasActiveHeadPreacher': instance.hasActiveHeadPreacher,
    };

_CentreDetail _$CentreDetailFromJson(Map<String, dynamic> json) =>
    _CentreDetail(
      id: json['id'] as String,
      name: json['name'] as String,
      hasActiveHeadPreacher: json['hasActiveHeadPreacher'] as bool?,
      city: json['city'] as String?,
      active: json['active'] as bool,
    );

Map<String, dynamic> _$CentreDetailToJson(_CentreDetail instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'hasActiveHeadPreacher': instance.hasActiveHeadPreacher,
      'city': instance.city,
      'active': instance.active,
    };
