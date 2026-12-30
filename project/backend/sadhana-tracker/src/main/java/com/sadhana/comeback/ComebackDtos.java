package com.sadhana.comeback;

import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

public final class ComebackDtos {

    private ComebackDtos() {}

    public record StatusResponse(
            UUID journeyId,
            String status,
            boolean showWelcomeScreen,
            int inactivityThresholdDays,
            LocalDate lastActivityDate,
            int journeyDay,
            String journeyMessage,
            int consecutiveDaysCount,
            List<String> completedMilestones,
            long totalPracticeDays,
            Double previousWeeklyPercent,
            List<String> scriptureRefs
    ) {}

    public record StartRequest(String mode) {}
}
