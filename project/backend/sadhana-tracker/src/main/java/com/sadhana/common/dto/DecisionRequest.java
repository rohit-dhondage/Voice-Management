package com.sadhana.common.dto;

import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

/**
 * Standard approval or rejection request.
 * Enforces mandatory non-empty reason whenever decision is REJECT.
 */
public record DecisionRequest(
        @NotNull(message = "Decision is required")
        DecisionType decision,

        @Size(max = 500, message = "Reason must not exceed 500 characters")
        String reason
) {
    @AssertTrue(message = "A non-empty reason (at least 3 characters) is required when rejecting")
    public boolean isReasonValidForDecision() {
        if (decision != DecisionType.REJECT) {
            return true;
        }
        return reason != null && reason.trim().length() >= 3;
    }
}
