package com.sadhana.preacher.controller;

import com.sadhana.common.dto.DecisionRequest;
import com.sadhana.common.response.ApiResponse;
import com.sadhana.preacher.dto.DevoteeSummaryResponse;
import com.sadhana.preacher.dto.MonitoredDevoteeItemResponse;
import com.sadhana.preacher.dto.PreacherDashboardResponse;
import com.sadhana.preacher.dto.PreacherRequestDataResponse;
import com.sadhana.preacher.dto.PromoteGroupRequest;
import com.sadhana.preacher.dto.ResidenceStatusUpdateRequest;
import com.sadhana.preacher.dto.SuspendDevoteeRequest;
import com.sadhana.preacher.service.PreacherService;
import com.sadhana.preacher.service.PreacherV2Service;
import com.sadhana.registration.dto.RegistrationStatusResponse;
import com.sadhana.registration.dto.RegistrationSummaryResponse;
import com.sadhana.sadhana.dto.AnalyticsPeriod;
import com.sadhana.sadhana.dto.SadhanaAnalyticsResponse;
import com.sadhana.sadhana.dto.SadhanaWeekResponse;
import com.sadhana.security.AuthenticatedUser;
import com.sadhana.seva.dto.SevaAssignmentResponse;
import com.sadhana.user.dto.UserProfileResponse;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.UUID;

/**
 * REST endpoints for preacher monitoring, registration approvals, and onboarding decisions.
 */
@Validated
@RestController
@RequestMapping("/api/v1/preacher")
public class PreacherController {

    private final PreacherService preacherService;
    private final PreacherV2Service preacherV2Service;

    public PreacherController(PreacherService preacherService, PreacherV2Service preacherV2Service) {
        this.preacherService = preacherService;
        this.preacherV2Service = preacherV2Service;
    }

    @GetMapping("/dashboard")
    public ApiResponse<PreacherDashboardResponse> getDashboard(
            @AuthenticationPrincipal AuthenticatedUser currentUser
    ) {
        return ApiResponse.ok("Dashboard retrieved", preacherService.getDashboard(currentUser.userId()));
    }

    @GetMapping("/counselees")
    public ApiResponse<List<DevoteeSummaryResponse>> listCounselees(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size
    ) {
        Page<DevoteeSummaryResponse> result =
                preacherService.listAssignedCounselees(currentUser.userId(), PageRequest.of(page, size));
        return ApiResponse.paginated("Assigned counselees retrieved", result);
    }

    @GetMapping("/centre-residents")
    public ApiResponse<List<DevoteeSummaryResponse>> listCentreResidents(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size
    ) {
        Page<DevoteeSummaryResponse> result =
                preacherService.listCentreResidents(currentUser.userId(), PageRequest.of(page, size));
        return ApiResponse.paginated("Centre residents retrieved", result);
    }

    @GetMapping("/registrations/pending")
    public ApiResponse<List<RegistrationSummaryResponse>> listPendingRegistrations(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size
    ) {
        Page<RegistrationSummaryResponse> result =
                preacherService.listPendingDevoteeRegistrations(currentUser.userId(), PageRequest.of(page, size));
        return ApiResponse.paginated("Pending registrations retrieved", result);
    }

    @PostMapping("/registrations/{id}/decision")
    public ApiResponse<RegistrationStatusResponse> decideRegistration(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id,
            @Valid @RequestBody DecisionRequest request
    ) {
        return ApiResponse.ok(
                "Registration decision recorded",
                preacherService.decideDevoteeRegistration(currentUser.userId(), id, request));
    }

    @GetMapping("/onboarding/pending")
    public ApiResponse<List<RegistrationSummaryResponse>> listPendingOnboarding(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size
    ) {
        Page<RegistrationSummaryResponse> result =
                preacherService.listPendingPreacherOnboarding(currentUser.userId(), PageRequest.of(page, size));
        return ApiResponse.paginated("Pending preacher onboarding requests retrieved", result);
    }

    @PostMapping("/onboarding/{id}/decision")
    public ApiResponse<RegistrationStatusResponse> decideOnboarding(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id,
            @Valid @RequestBody DecisionRequest request
    ) {
        return ApiResponse.ok(
                "Preacher onboarding decision recorded",
                preacherService.decidePreacherOnboarding(currentUser.userId(), id, request));
    }

    // --- Preacher v0.4.0 Controls ---

    @GetMapping("/devotees")
    public ApiResponse<List<MonitoredDevoteeItemResponse>> listMonitoredDevotees(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(required = false) UUID groupId,
            @RequestParam(required = false) String search,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size
    ) {
        return ApiResponse.paginated("Monitored devotees retrieved",
                preacherV2Service.listMonitoredDevotees(
                        currentUser.userId(), groupId, search, PageRequest.of(page, size)));
    }

    @PostMapping("/devotees/{id}/suspend")
    public ApiResponse<UserProfileResponse> suspendDevotee(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id,
            @Valid @RequestBody(required = false) SuspendDevoteeRequest request
    ) {
        return ApiResponse.ok("Devotee account suspended",
                preacherV2Service.suspendDevotee(currentUser.userId(), id, request));
    }

    @PostMapping("/devotees/{id}/reactivate")
    public ApiResponse<UserProfileResponse> reactivateDevotee(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id,
            @Valid @RequestBody(required = false) SuspendDevoteeRequest request
    ) {
        return ApiResponse.ok("Devotee account reactivated",
                preacherV2Service.reactivateDevotee(currentUser.userId(), id, request));
    }

    @PutMapping("/devotees/{id}/residence-status")
    public ApiResponse<UserProfileResponse> updateResidenceStatus(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id,
            @Valid @RequestBody ResidenceStatusUpdateRequest request
    ) {
        return ApiResponse.ok("Residence status updated",
                preacherV2Service.updateResidenceStatus(currentUser.userId(), id, request));
    }

    @PostMapping("/counselees/{id}/promote")
    public ApiResponse<UserProfileResponse> promoteCounselee(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id,
            @Valid @RequestBody PromoteGroupRequest request
    ) {
        return ApiResponse.ok("Devotee promoted to new group",
                preacherV2Service.promoteCounselee(currentUser.userId(), id, request));
    }

    @GetMapping("/devotees/{devoteeId}/sadhana")
    public ApiResponse<List<SadhanaWeekResponse>> getDevoteeSadhanaHistory(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID devoteeId,
            @RequestParam(required = false) java.time.LocalDate fromDate,
            @RequestParam(required = false) java.time.LocalDate toDate
    ) {
        return ApiResponse.ok("Devotee Sadhana history retrieved",
                preacherV2Service.getDevoteeSadhanaHistory(currentUser.userId(), devoteeId, fromDate, toDate));
    }

    @GetMapping("/devotees/{devoteeId}/analytics")
    public ApiResponse<SadhanaAnalyticsResponse> getDevoteeAnalytics(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID devoteeId,
            @RequestParam(defaultValue = "EIGHT_WEEKS") AnalyticsPeriod period
    ) {
        return ApiResponse.ok("Devotee Sadhana analytics retrieved",
                preacherV2Service.getDevoteeAnalytics(currentUser.userId(), devoteeId, period));
    }

    @GetMapping("/devotees/{devoteeId}/seva")
    public ApiResponse<List<SevaAssignmentResponse>> getDevoteeSevaHistory(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID devoteeId,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size
    ) {
        return ApiResponse.paginated("Devotee Seva history retrieved",
                preacherV2Service.getDevoteeSevaHistory(currentUser.userId(), devoteeId, PageRequest.of(page, size)));
    }

    @GetMapping("/requests/pending")
    public ApiResponse<List<PreacherRequestDataResponse>> listPendingRequests(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size
    ) {
        return ApiResponse.paginated("Pending preacher requests retrieved",
                preacherV2Service.listPendingRequests(currentUser.userId(), PageRequest.of(page, size)));
    }

    @PostMapping("/requests/{id}/decision")
    public ApiResponse<PreacherRequestDataResponse> decidePendingRequest(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id,
            @Valid @RequestBody DecisionRequest request
    ) {
        return ApiResponse.ok("Preacher request decision recorded",
                preacherV2Service.decidePendingRequest(currentUser.userId(), id, request));
    }
}
