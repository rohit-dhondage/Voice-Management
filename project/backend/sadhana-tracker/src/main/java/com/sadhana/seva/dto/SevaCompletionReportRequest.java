package com.sadhana.seva.dto;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public record SevaCompletionReportRequest(
        @NotNull(message = "completed flag is required")
        Boolean completed,

        @Size(max = 500)
        String remarks
) {
}
