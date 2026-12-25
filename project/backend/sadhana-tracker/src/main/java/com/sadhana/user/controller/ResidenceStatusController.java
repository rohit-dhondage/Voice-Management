package com.sadhana.user.controller;

import com.sadhana.common.dto.DecisionRequest;
import com.sadhana.common.response.ApiResponse;
import com.sadhana.security.AuthenticatedUser;
import com.sadhana.user.dto.ResidenceStatusChangeCreateRequest;
import com.sadhana.user.dto.ResidenceStatusChangeResponse;
import com.sadhana.user.service.ResidenceStatusService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.UUID;

/**
 * REST endpoints for devotee residence status change requests and counsellor decisions.
 */
@Validated
@RestController
@RequestMapping("/api/v1")
public class ResidenceStatusController {

    private final ResidenceStatusService residenceStatusService;

    public ResidenceStatusController(ResidenceStatusService residenceStatusService) {
        this.residenceStatusService = residenceStatusService;
    }

    @PostMapping("/residence-status-requests")
    @ResponseStatus(HttpStatus.CREATED)
    public ApiResponse<ResidenceStatusChangeResponse> submitRequest(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @Valid @RequestBody ResidenceStatusChangeCreateRequest request
    ) {
        return ApiResponse.ok(
                "Residence status change request submitted",
                residenceStatusService.submitRequest(currentUser.userId(), request));
    }

    @GetMapping("/residence-status-requests/me")
    public ApiResponse<List<ResidenceStatusChangeResponse>> getMyRequests(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size
    ) {
        Page<ResidenceStatusChangeResponse> result =
                residenceStatusService.listMyRequests(currentUser.userId(), PageRequest.of(page, size));
        return ApiResponse.paginated("Residence status change requests retrieved", result);
    }

    @PreAuthorize("hasRole('PREACHER')")
    @GetMapping("/preacher/residence-status-requests/pending")
    public ApiResponse<List<ResidenceStatusChangeResponse>> getPendingRequests(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size
    ) {
        Page<ResidenceStatusChangeResponse> result =
                residenceStatusService.listPendingForCounsellor(currentUser.userId(), PageRequest.of(page, size));
        return ApiResponse.paginated("Pending residence status requests retrieved", result);
    }

    @PreAuthorize("hasRole('PREACHER')")
    @PostMapping("/preacher/residence-status-requests/{id}/decision")
    public ApiResponse<ResidenceStatusChangeResponse> decideRequest(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id,
            @Valid @RequestBody DecisionRequest decision
    ) {
        return ApiResponse.ok(
                "Residence status decision recorded",
                residenceStatusService.decideRequest(currentUser.userId(), id, decision));
    }

    @DeleteMapping("/residence-status-requests/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void cancelRequest(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id
    ) {
        residenceStatusService.cancelRequest(currentUser.userId(), id);
    }
}
