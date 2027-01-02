package com.sadhana.morningprogram.controller;

import com.sadhana.common.dto.DecisionRequest;
import com.sadhana.common.response.ApiResponse;
import com.sadhana.morningprogram.dto.MpDtos.*;
import com.sadhana.morningprogram.service.MorningProgramService;
import com.sadhana.security.AuthenticatedUser;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

@Validated
@RestController
@RequestMapping("/api/v1")
public class MorningProgramController {

    private final MorningProgramService service;

    public MorningProgramController(MorningProgramService service) {
        this.service = service;
    }

    // ── Appointments ─────────────────────────────────────────────────────────

    @GetMapping("/mp-incharge/appointments/current")
    public ApiResponse<MpCurrentAppointmentsDto> getCurrentAppointments(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(required = false) UUID centreId
    ) {
        return ApiResponse.ok("Current MP Incharge appointments retrieved",
                service.getCurrentAppointments(currentUser, centreId));
    }

    @GetMapping("/mp-incharge/appointments/history")
    public ApiResponse<List<MpAppointmentDto>> getAppointmentHistory(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(required = false) UUID centreId,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size
    ) {
        Page<MpAppointmentDto> result =
                service.getAppointmentHistory(currentUser, centreId, PageRequest.of(page, size));
        return ApiResponse.paginated("MP Incharge appointment history retrieved", result);
    }

    @PostMapping("/mp-incharge/appointments")
    @ResponseStatus(HttpStatus.CREATED)
    public ApiResponse<MpAppointmentDto> appoint(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @Valid @RequestBody MpAppointmentCreateRequest req
    ) {
        return ApiResponse.ok("MP Incharge appointed", service.appoint(currentUser, req));
    }

    @PostMapping("/mp-incharge/appointments/{id}/terminate")
    public ApiResponse<MpAppointmentDto> terminate(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id,
            @Valid @RequestBody MpAppointmentTerminateRequest req
    ) {
        return ApiResponse.ok("MP Incharge appointment terminated",
                service.terminate(currentUser, id, req));
    }

    @PostMapping("/mp-incharge/appointments/resign")
    public ApiResponse<MpAppointmentDto> resign(@AuthenticationPrincipal AuthenticatedUser currentUser) {
        return ApiResponse.ok("Resigned from MP Incharge appointment", service.resign(currentUser));
    }

    // ── Handovers ────────────────────────────────────────────────────────────

    @GetMapping("/mp-incharge/handovers")
    public ApiResponse<List<MpHandoverDto>> listHandovers(
            @AuthenticationPrincipal AuthenticatedUser currentUser
    ) {
        return ApiResponse.ok("Handover requests retrieved", service.listHandovers(currentUser));
    }

    @PostMapping("/mp-incharge/handovers")
    @ResponseStatus(HttpStatus.CREATED)
    public ApiResponse<MpHandoverDto> createHandover(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @Valid @RequestBody MpHandoverCreateRequest req
    ) {
        return ApiResponse.ok("Handover request created", service.createHandover(currentUser, req));
    }

    @PostMapping("/mp-incharge/handovers/{id}/decision")
    public ApiResponse<MpHandoverDto> decideHandover(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id,
            @Valid @RequestBody DecisionRequest req
    ) {
        return ApiResponse.ok("Handover decision recorded", service.decideHandover(currentUser, id, req));
    }

    @PostMapping("/mp-incharge/handovers/{id}/reclaim")
    public ApiResponse<MpHandoverDto> reclaimHandover(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id
    ) {
        return ApiResponse.ok("Temporary handover reclaimed", service.reclaimHandover(currentUser, id));
    }

    // ── Centre Activities Config ─────────────────────────────────────────────

    @GetMapping("/centres/{centreId}/morning-program/activities")
    public ApiResponse<List<MpActivityDto>> listActivities(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID centreId,
            @RequestParam(defaultValue = "false") boolean includeInactive
    ) {
        return ApiResponse.ok("Morning Program activities retrieved",
                service.listActivities(currentUser, centreId, includeInactive));
    }

    @PostMapping("/centres/{centreId}/morning-program/activities")
    @ResponseStatus(HttpStatus.CREATED)
    public ApiResponse<MpActivityDto> addActivity(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID centreId,
            @Valid @RequestBody MpActivityUpsertRequest req
    ) {
        return ApiResponse.ok("Morning Program activity created",
                service.addActivity(currentUser, centreId, req));
    }

    @PatchMapping("/centres/{centreId}/morning-program/activities/{activityId}")
    public ApiResponse<MpActivityDto> patchActivity(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID centreId,
            @PathVariable UUID activityId,
            @Valid @RequestBody MpActivityPatchRequest req
    ) {
        return ApiResponse.ok("Morning Program activity updated",
                service.patchActivity(currentUser, centreId, activityId, req));
    }

    // ── Attendance & Insights ────────────────────────────────────────────────

    @GetMapping("/mp-incharge/attendance")
    public ApiResponse<MpAttendanceSheetDto> getAttendanceSheet(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate date,
            @RequestParam(required = false) UUID groupId,
            @RequestParam(defaultValue = "ALL") String status
    ) {
        return ApiResponse.ok("Morning Program attendance sheet retrieved",
                service.getAttendanceSheet(currentUser, date, groupId, status));
    }

    @PutMapping("/mp-incharge/attendance/bulk")
    public ApiResponse<MpAttendanceSheetDto> saveAttendanceBulk(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @Valid @RequestBody MpAttendanceBulkRequest req
    ) {
        return ApiResponse.ok("Morning Program attendance saved",
                service.saveAttendanceBulk(currentUser, req));
    }

    @GetMapping("/mp-incharge/insights")
    public ApiResponse<MpInsightsDto> getInsights(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate startDate,
            @RequestParam @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate endDate,
            @RequestParam(required = false) UUID groupId
    ) {
        return ApiResponse.ok("Morning Program insights retrieved",
                service.getInsights(currentUser, startDate, endDate, groupId));
    }

    // ── Devotee Self-View & Preacher Read-only View ──────────────────────────

    @GetMapping("/morning-program/me")
    public ApiResponse<MpDevoteeHistoryDto> getMyHistory(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate startDate,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate endDate
    ) {
        return ApiResponse.ok("Own Morning Program attendance retrieved",
                service.getMyHistory(currentUser, startDate, endDate));
    }

    @GetMapping("/preacher/devotees/{devoteeId}/morning-program")
    public ApiResponse<MpPreacherDevoteeViewDto> getPreacherView(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID devoteeId,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate startDate,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate endDate
    ) {
        return ApiResponse.ok("Devotee Morning Program attendance retrieved",
                service.getPreacherView(currentUser, devoteeId, startDate, endDate));
    }
}
