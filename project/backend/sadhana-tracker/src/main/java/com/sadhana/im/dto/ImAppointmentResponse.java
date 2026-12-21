package com.sadhana.im.dto;

import java.time.Instant;
import java.util.UUID;

public record ImAppointmentResponse(
        UUID id,
        UUID centreId,
        UUID devoteeId,
        String devoteeName,
        String status,
        Instant startedAt,
        Instant endedAt
) {
}
