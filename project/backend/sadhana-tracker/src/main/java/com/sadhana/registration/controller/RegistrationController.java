package com.sadhana.registration.controller;

import com.sadhana.common.response.ApiResponse;
import com.sadhana.registration.dto.DevoteeRegistrationRequest;
import com.sadhana.registration.dto.DevoteeRegistrationResubmitRequest;
import com.sadhana.registration.dto.PreacherOnboardingRequest;
import com.sadhana.registration.dto.RegistrationOptionsResponse;
import com.sadhana.registration.dto.RegistrationStatusResponse;
import com.sadhana.registration.service.RegistrationService;
import com.sadhana.security.AuthenticatedUser;
import com.sadhana.user.dto.AuditHistoryItemResponse;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.UUID;

/**
 * REST endpoints for devotee & preacher registration, options, status, and resubmission.
 */
@RestController
@RequestMapping("/api/v1/registrations")
public class RegistrationController {

    private final RegistrationService registrationService;

    public RegistrationController(RegistrationService registrationService) {
        this.registrationService = registrationService;
    }

    @PostMapping("/devotees")
    @ResponseStatus(HttpStatus.CREATED)
    public ApiResponse<RegistrationStatusResponse> registerDevotee(
            @Valid @RequestBody DevoteeRegistrationRequest request
    ) {
        return ApiResponse.ok(
                "Registration submitted and pending preacher approval",
                registrationService.registerDevotee(request));
    }

    @PostMapping("/preachers")
    @ResponseStatus(HttpStatus.CREATED)
    public ApiResponse<RegistrationStatusResponse> registerPreacher(
            @Valid @RequestBody PreacherOnboardingRequest request
    ) {
        return ApiResponse.ok(
                "Preacher onboarding submitted",
                registrationService.registerPreacher(request));
    }

    @GetMapping("/options")
    public ApiResponse<RegistrationOptionsResponse> getOptions() {
        return ApiResponse.ok(
                "Registration options retrieved",
                registrationService.getRegistrationOptions());
    }

    @GetMapping("/me/status")
    public ApiResponse<RegistrationStatusResponse> getMyStatus(
            @AuthenticationPrincipal AuthenticatedUser currentUser
    ) {
        return ApiResponse.ok(
                "Registration status retrieved",
                registrationService.getMyRegistrationStatus(currentUser.userId()));
    }

    @PostMapping("/me/resubmit")
    public ApiResponse<RegistrationStatusResponse> resubmit(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @Valid @RequestBody DevoteeRegistrationResubmitRequest request
    ) {
        return ApiResponse.ok(
                "Registration resubmitted successfully",
                registrationService.resubmitDevoteeRegistration(currentUser.userId(), request));
    }

    @GetMapping("/{id}/history")
    public ApiResponse<List<AuditHistoryItemResponse>> getHistory(
            @PathVariable UUID id,
            @AuthenticationPrincipal AuthenticatedUser currentUser
    ) {
        return ApiResponse.ok(
                "Registration history retrieved",
                registrationService.getRegistrationHistory(id, currentUser));
    }
}
