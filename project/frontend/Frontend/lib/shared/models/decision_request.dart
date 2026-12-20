/// Exact decision enum matching `DecisionRequest.decision` in `openapi.yaml` (v0.2.0).
enum DecisionAction {
  approve('APPROVE', 'Approve'),
  reject('REJECT', 'Reject');

  const DecisionAction(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

/// Request DTO matching `DecisionRequest` (`oneOf` APPROVE / REJECT) in
/// `openapi.yaml` (v0.2.0). When `decision == REJECT`, `reason` (3..500 chars)
/// is mandatory.
class DecisionRequestDto {
  const DecisionRequestDto({
    required this.decision,
    this.reason,
  });

  final DecisionAction decision;
  final String? reason;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'decision': decision.apiValue,
        'reason': decision == DecisionAction.reject ? reason?.trim() : reason,
      };
}
