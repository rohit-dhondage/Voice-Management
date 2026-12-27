import '../../../core/network/app_failure.dart';

export '../../profile/domain/profile_models.dart'
    show AuditHistoryItem, CentreTransferRequest, CentreTransferStatus;

/// Result wrapper for the Centre Transfer module (`lib/features/centre_transfer`).
sealed class CentreTransferResult<T> {
  const CentreTransferResult();
}

final class CentreTransferSuccess<T> extends CentreTransferResult<T> {
  const CentreTransferSuccess(this.value);

  final T value;
}

final class CentreTransferError<T> extends CentreTransferResult<T> {
  const CentreTransferError(this.failure);

  final AppFailure failure;
}
