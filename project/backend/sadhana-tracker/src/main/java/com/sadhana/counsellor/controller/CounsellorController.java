package com.sadhana.counsellor.controller;

import com.sadhana.common.dto.DecisionRequest;
import com.sadhana.common.response.ApiResponse;
import com.sadhana.counsellor.dto.CounsellorChangeCreateRequest;
import com.sadhana.counsellor.dto.CounsellorChangeResponse;
import com.sadhana.counsellor.service.CounsellorService;
import com.sadhana.registration.dto.CounsellorSummaryResponse;
import com.sadhana.security.AuthenticatedUser;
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
 * REST endpoints for available counsellors and counsellor-change workflows.
 */
@Validated
@RestController
@RequestMapping("/api/v1")
public class CounsellorController {

    private final CounsellorService counsellorService;

    public CounsellorController(CounsellorService counsellorService) {
        this.counsellorService = counsellorService;
    }

    @GetMapping("/preachers/available")
    public ApiResponse<List<CounsellorSummaryResponse>> getAvailableCounsellors(
            @RequestParam(required = false) UUID centreId,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size
    ) {
        Page<CounsellorSummaryResponse> result =
                counsellorService.listAvailableCounsellors(centreId, PageRequest.of(page, size));
        return ApiResponse.paginated("Available counsellors retrieved", result);
    }

    @PostMapping("/counsellor-change-requests")
    @ResponseStatus(HttpStatus.CREATED)
    public ApiResponse<CounsellorChangeResponse> submitChangeRequest(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @Valid @RequestBody CounsellorChangeCreateRequest request
    ) {
        return ApiResponse.ok(
                "Counsellor change request submitted",
                counsellorService.submitChangeRequest(currentUser.userId(), request));
    }

    @GetMapping("/counsellor-change-requests/me")
    public ApiResponse<List<CounsellorChangeResponse>> getMyRequests(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size
    ) {
        Page<CounsellorChangeResponse> result =
                counsellorService.listMyRequests(currentUser.userId(), PageRequest.of(page, size));
        return ApiResponse.paginated("Counsellor change requests retrieved", result);
    }

    @PreAuthorize("hasRole('PREACHER')")
    @GetMapping("/counsellor-change-requests/pending")
    public ApiResponse<List<CounsellorChangeResponse>> getPendingRequests(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size
    ) {
        Page<CounsellorChangeResponse> result =
                counsellorService.listPendingForCounsellor(currentUser.userId(), PageRequest.of(page, size));
        return ApiResponse.paginated("Pending counsellor change requests retrieved", result);
    }

    @PreAuthorize("hasRole('PREACHER')")
    @PostMapping("/counsellor-change-requests/{id}/decision")
    public ApiResponse<CounsellorChangeResponse> decideRequest(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id,
            @Valid @RequestBody DecisionRequest decision
    ) {
        return ApiResponse.ok(
                "Decision recorded",
                counsellorService.decideChangeRequest(currentUser.userId(), id, decision));
    }

    @DeleteMapping("/counsellor-change-requests/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void cancelRequest(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id
    ) {
        counsellorService.cancelChangeRequest(currentUser.userId(), id);
    }
}
