package com.sadhana.centre.dto;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.util.UUID;

public record CentreTransferCreateRequest(
        @NotNull(message = "Destination centre ID is required")
        UUID destinationCentreId,

        @Size(max = 500, message = "Reason must not exceed 500 characters")
        String reason
) {
}
