package com.sadhana.centre.controller;

import com.sadhana.centre.dto.CentreTransferCreateRequest;
import com.sadhana.centre.dto.CentreTransferResponse;
import com.sadhana.centre.service.CentreTransferService;
import com.sadhana.common.dto.DecisionRequest;
import com.sadhana.common.response.ApiResponse;
import com.sadhana.security.AuthenticatedUser;
import com.sadhana.user.dto.AuditHistoryItemResponse;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.validation.annotation.Validated;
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
 * REST endpoints for two-stage centre transfer requests and centre history.
 */
@Validated
@RestController
@RequestMapping("/api/v1")
public class CentreTransferController {

    private final CentreTransferService centreTransferService;

    public CentreTransferController(CentreTransferService centreTransferService) {
        this.centreTransferService = centreTransferService;
    }

    @PostMapping("/centre-transfer-requests")
    @ResponseStatus(HttpStatus.CREATED)
    public ApiResponse<CentreTransferResponse> submitTransferRequest(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @Valid @RequestBody CentreTransferCreateRequest request
    ) {
        return ApiResponse.ok(
                "Centre transfer request submitted",
                centreTransferService.submitTransferRequest(currentUser.userId(), request));
    }

    @GetMapping("/centre-transfer-requests/me")
    public ApiResponse<List<CentreTransferResponse>> getMyTransferRequests(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size
    ) {
        Page<CentreTransferResponse> result =
                centreTransferService.listMyTransferRequests(currentUser.userId(), PageRequest.of(page, size));
        return ApiResponse.paginated("Centre transfer requests retrieved", result);
    }

    @PreAuthorize("hasRole('PREACHER')")
    @GetMapping("/centre-transfer-requests/pending")
    public ApiResponse<List<CentreTransferResponse>> getPendingTransfers(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size
    ) {
        Page<CentreTransferResponse> result =
                centreTransferService.listPendingForPreacher(currentUser.userId(), PageRequest.of(page, size));
        return ApiResponse.paginated("Pending centre transfer requests retrieved", result);
    }

    @PreAuthorize("hasRole('PREACHER')")
    @PostMapping("/centre-transfer-requests/{id}/decision")
    public ApiResponse<CentreTransferResponse> decideTransfer(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id,
            @Valid @RequestBody DecisionRequest decision
    ) {
        return ApiResponse.ok(
                "Centre transfer decision recorded",
                centreTransferService.decideTransferRequest(currentUser.userId(), id, decision));
    }

    @GetMapping("/users/me/centre-history")
    public ApiResponse<List<AuditHistoryItemResponse>> getMyCentreHistory(
            @AuthenticationPrincipal AuthenticatedUser currentUser
    ) {
        return ApiResponse.ok(
                "Centre history retrieved",
                centreTransferService.getMyCentreHistory(currentUser.userId()));
    }
}
