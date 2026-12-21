package com.sadhana.sadhana.dto;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.Size;

import java.util.List;

/**
 * Client request to correct an existing Sadhana entry before Monday 11:59 PM IST lock.
 */
public record SadhanaEntryCorrectRequest(
        @NotEmpty(message = "At least one activity value is required")
        @Valid
        List<SadhanaActivityInput> activities,

        @Size(max = 500, message = "Remarks must not exceed 500 characters")
        String remarks,

        @Size(max = 500, message = "Correction reason must not exceed 500 characters")
        String correctionReason
) {
}
