package com.sadhana.preacher.dto;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.util.UUID;

/**
 * Direct group promotion request by a devotee's assigned counsellor.
 */
public record PromoteGroupRequest(
        @NotNull(message = "targetGroupId is required")
        UUID targetGroupId,

        @Size(max = 500)
        String reason
) {
}
