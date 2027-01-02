package com.sadhana.morningprogram.dto;

import com.sadhana.morningprogram.entity.MpAbsenceReason;
import com.sadhana.morningprogram.entity.MpAppointmentStatus;
import com.sadhana.morningprogram.entity.MpAppointmentType;
import com.sadhana.morningprogram.entity.MpAttendanceStatus;
import com.sadhana.morningprogram.entity.MpHandoverStatus;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

public final class MpDtos {

    private MpDtos() {
    }

    public record MpActivityDto(
            UUID id,
            UUID centreId,
            String code,
            String name,
            String sadhanaCrossCheckCode,
            int displayOrder,
            boolean active
    ) {
    }

    public record MpActivityUpsertRequest(
            @NotBlank @Size(min = 2, max = 50) String code,
            @NotBlank @Size(min = 2, max = 100) String name,
            String sadhanaCrossCheckCode,
            @Min(1) Integer displayOrder
    ) {
    }

    public record MpActivityPatchRequest(
            @Size(min = 2, max = 100) String name,
            String sadhanaCrossCheckCode,
            @Min(1) Integer displayOrder,
            Boolean active
    ) {
    }

    public record MpAppointmentDto(
            UUID id,
            UUID centreId,
            UUID devoteeId,
            String devoteeName,
            String devoteeUniqueId,
            MpAppointmentType appointmentType,
            MpAppointmentStatus status,
            String appointedByName,
            Instant startedAt,
            Instant endedAt,
            String endReason
    ) {
    }

    public record MpAppointmentCreateRequest(
            @NotNull UUID devoteeId,
            @NotNull MpAppointmentType appointmentType
    ) {
    }

    public record MpAppointmentTerminateRequest(
            @NotBlank @Size(min = 3, max = 500) String reason
    ) {
    }

    public record MpHandoverDto(
            UUID id,
            UUID centreId,
            UUID fromDevoteeId,
            String fromDevoteeName,
            UUID toDevoteeId,
            String toDevoteeName,
            MpHandoverStatus status,
            String note,
            String rejectionReason,
            Instant createdAt,
            Instant decidedAt,
            Instant reclaimedAt
    ) {
    }

    public record MpHandoverCreateRequest(
            @NotNull UUID toDevoteeId,
            @Size(max = 500) String note
    ) {
    }

    public record MpCurrentAppointmentsDto(
            MpAppointmentDto main,
            MpAppointmentDto backup,
            MpHandoverDto activeHandover
    ) {
    }

    public record MpActivityEntryDto(
            UUID activityId,
            String activityCode,
            String activityName,
            MpAttendanceStatus status,
            MpAbsenceReason reason,
            String customNote,
            Instant updatedAt
    ) {
    }

    public record MpDevoteeDayRowDto(
            UUID devoteeId,
            String devoteeName,
            String uniqueId,
            UUID groupId,
            String groupName,
            boolean onBreakSnapshot,
            boolean isSelfRow,
            List<MpActivityEntryDto> entries
    ) {
    }

    public record MpDailySummaryDto(
            int totalResidents,
            int markedResidents,
            int onBreakCount,
            int presentCount,
            int lateCount,
            int absentCount,
            int unmarkedCount
    ) {
    }

    public record MpAttendanceSheetDto(
            LocalDate date,
            boolean isLocked,
            Instant lockAtUtc,
            List<MpActivityDto> activities,
            MpDailySummaryDto summary,
            List<MpDevoteeDayRowDto> rows
    ) {
    }

    public record MpAttendanceBulkItem(
            @NotNull UUID devoteeId,
            @NotNull UUID activityId,
            @NotNull MpAttendanceStatus status,
            MpAbsenceReason reason,
            @Size(max = 300) String customNote
    ) {
    }

    public record MpAttendanceBulkRequest(
            @NotNull LocalDate date,
            @NotEmpty @Valid List<MpAttendanceBulkItem> entries,
            Boolean sendNotifications
    ) {
    }

    public record MpReasonBreakdownItem(String reason, int count) {
    }

    public record MpConsecutiveAbsenceAlert(
            UUID devoteeId,
            String devoteeName,
            String uniqueId,
            String groupName,
            int consecutiveDays
    ) {
    }

    public record MpDevoteeInsightItem(
            UUID devoteeId,
            String devoteeName,
            String uniqueId,
            String groupName,
            double attendancePercentage,
            int eligibleDays,
            int onBreakDays,
            int presentCount,
            int lateCount,
            int absentCount
    ) {
    }

    public record MpInsightsDto(
            LocalDate startDate,
            LocalDate endDate,
            double overallAttendancePercentage,
            List<MpDevoteeInsightItem> devoteeInsights,
            List<MpConsecutiveAbsenceAlert> consecutiveAbsenceAlerts,
            List<MpReasonBreakdownItem> reasonBreakdown
    ) {
    }

    public record MpDayHistoryRecordDto(
            LocalDate date,
            boolean onBreakSnapshot,
            List<MpActivityEntryDto> entries
    ) {
    }

    public record MpDevoteeHistoryDto(
            double attendancePercentage,
            int currentFullStreakDays,
            int bestFullStreakDays,
            List<Integer> milestonesReached,
            List<MpDayHistoryRecordDto> days
    ) {
    }

    public record MpMismatchFlagDto(
            LocalDate date,
            String activityCode,
            String activityName,
            MpAttendanceStatus mpStatus,
            String sadhanaStatus
    ) {
    }

    public record MpPreacherDevoteeViewDto(
            UUID devoteeId,
            String devoteeName,
            String uniqueId,
            double attendancePercentage,
            int currentFullStreakDays,
            int onBreakDays,
            List<MpReasonBreakdownItem> reasonBreakdown,
            List<MpMismatchFlagDto> mismatchFlags,
            List<MpDayHistoryRecordDto> days
    ) {
    }
}
