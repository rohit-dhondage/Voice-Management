package com.sadhana.preacher.controller;

import com.sadhana.common.dto.DecisionRequest;
import com.sadhana.common.response.ApiResponse;
import com.sadhana.preacher.dto.DevoteeSummaryResponse;
import com.sadhana.preacher.dto.PreacherDashboardResponse;
import com.sadhana.preacher.service.PreacherService;
import com.sadhana.registration.dto.RegistrationStatusResponse;
import com.sadhana.registration.dto.RegistrationSummaryResponse;
import com.sadhana.security.AuthenticatedUser;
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

    public PreacherController(PreacherService preacherService) {
        this.preacherService = preacherService;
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
}
