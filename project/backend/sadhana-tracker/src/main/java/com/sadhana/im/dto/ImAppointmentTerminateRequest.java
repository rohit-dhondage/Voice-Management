package com.sadhana.im.dto;

import jakarta.validation.constraints.Size;

public record ImAppointmentTerminateRequest(
        @Size(max = 500)
        String reason
) {
}
