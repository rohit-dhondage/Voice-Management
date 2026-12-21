package com.sadhana.seva.dto;

import java.time.LocalDate;
import java.util.List;

public record WeeklySevaRosterResponse(
        LocalDate weekStartDate,
        LocalDate weekEndDate,
        List<SevaAssignmentResponse> assignments
) {
}
