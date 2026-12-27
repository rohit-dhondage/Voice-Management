import '../../../core/utils/date_time_utils.dart';
import '../domain/centre_transfer_models.dart';

/// Request DTO matching `CentreTransferRequestCreate` in `openapi.yaml` (v0.4.0).
class CentreTransferCreateDto {
  const CentreTransferCreateDto({
    required this.destinationCentreId,
    this.reason,
  });

  final String destinationCentreId;
  final String? reason;

  Map<String, dynamic> toJson() {
    final trimmed = reason?.trim();
    return <String, dynamic>{
      'destinationCentreId': destinationCentreId,
      if (trimmed != null && trimmed.isNotEmpty) 'reason': trimmed,
    };
  }
}

/// DTO parsers matching Centre Transfer schemas in `openapi.yaml` (v0.4.0).
abstract final class CentreTransferDto {
  static CentreTransferStatus _parseStatus(String? raw) {
    return CentreTransferStatus.values.firstWhere(
      (s) => s.apiValue == raw,
      orElse: () => CentreTransferStatus.pendingCurrentCounsellor,
    );
  }

  static CentreTransferRequest fromJson(Map<String, dynamic> json) {
    return CentreTransferRequest(
      id: json['id'] as String,
      userId: json['userId'] as String? ?? '',
      sourceCentreId: json['sourceCentreId'] as String? ?? '',
      destinationCentreId: json['destinationCentreId'] as String? ?? '',
      status: _parseStatus(json['status'] as String?),
      reason: json['reason'] as String?,
      decisionReason: json['decisionReason'] as String?,
      createdAt: AppDateTimeUtils.parseUtcTimestamp(
        json['createdAt'] as String,
      ),
    );
  }

  static AuditHistoryItem historyFromJson(Map<String, dynamic> json) {
    return AuditHistoryItem(
      id: json['id'] as String? ?? '',
      action: json['action'] as String? ?? '',
      actorId: json['actorId'] as String? ?? '',
      actorName: json['actorName'] as String?,
      previousValue: json['previousValue']?.toString(),
      newValue: json['newValue']?.toString(),
      reason: json['reason'] as String?,
      timestamp: AppDateTimeUtils.parseUtcTimestamp(
        json['timestamp'] as String,
      ),
    );
  }
}
