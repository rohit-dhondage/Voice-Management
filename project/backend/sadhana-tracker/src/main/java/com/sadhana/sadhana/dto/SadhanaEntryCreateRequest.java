package com.sadhana.sadhana.dto;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.time.LocalDate;
import java.util.List;

/**
 * Client request to submit a daily Sadhana entry.
 * Authoritative scores are calculated exclusively by the backend.
 */
public record SadhanaEntryCreateRequest(
        @NotNull(message = "Entry date is required")
        LocalDate entryDate,

        @NotEmpty(message = "At least one activity value is required")
        @Valid
        List<SadhanaActivityInput> activities,

        @Size(max = 500, message = "Remarks must not exceed 500 characters")
        String remarks
) {
}
