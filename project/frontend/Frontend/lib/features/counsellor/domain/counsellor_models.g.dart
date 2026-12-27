// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'counsellor_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_CounsellorSummary _$CounsellorSummaryFromJson(Map<String, dynamic> json) =>
    _CounsellorSummary(
      id: json['id'] as String,
      name: json['name'] as String,
      centreId: json['centreId'] as String?,
      centreName: json['centreName'] as String?,
    );

Map<String, dynamic> _$CounsellorSummaryToJson(_CounsellorSummary instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'centreId': instance.centreId,
      'centreName': instance.centreName,
    };

_ApiCounsellorChangeRequest _$ApiCounsellorChangeRequestFromJson(
  Map<String, dynamic> json,
) => _ApiCounsellorChangeRequest(
  id: json['id'] as String,
  devoteeId: json['devoteeId'] as String,
  currentCounsellorId: json['currentCounsellorId'] as String,
  requestedCounsellorId: json['requestedCounsellorId'] as String,
  requestedCounsellorName: json['requestedCounsellorName'] as String?,
  status: json['status'] as String,
  reason: json['reason'] as String?,
  decisionReason: json['decisionReason'] as String?,
  createdAt: DateTime.parse(json['createdAt'] as String),
  updatedAt: json['updatedAt'] == null
      ? null
      : DateTime.parse(json['updatedAt'] as String),
);

Map<String, dynamic> _$ApiCounsellorChangeRequestToJson(
  _ApiCounsellorChangeRequest instance,
) => <String, dynamic>{
  'id': instance.id,
  'devoteeId': instance.devoteeId,
  'currentCounsellorId': instance.currentCounsellorId,
  'requestedCounsellorId': instance.requestedCounsellorId,
  'requestedCounsellorName': instance.requestedCounsellorName,
  'status': instance.status,
  'reason': instance.reason,
  'decisionReason': instance.decisionReason,
  'createdAt': instance.createdAt.toIso8601String(),
  'updatedAt': instance.updatedAt?.toIso8601String(),
};
