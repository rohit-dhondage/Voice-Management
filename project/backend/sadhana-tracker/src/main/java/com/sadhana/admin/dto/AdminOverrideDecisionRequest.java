package com.sadhana.admin.dto;

import com.sadhana.common.dto.DecisionType;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public record AdminOverrideDecisionRequest(
        @NotNull DecisionType decision,
        @NotBlank @Size(min = 10, max = 500) String reason,
        boolean emergency
) {
}
