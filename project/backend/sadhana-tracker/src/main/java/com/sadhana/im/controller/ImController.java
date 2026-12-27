package com.sadhana.im.controller;

import com.sadhana.common.dto.DecisionRequest;
import com.sadhana.common.response.ApiResponse;
import com.sadhana.im.dto.CustomSevaCreateRequest;
import com.sadhana.im.dto.CustomSevaUpdateRequest;
import com.sadhana.im.dto.ImAppointmentCreateRequest;
import com.sadhana.im.dto.ImAppointmentResponse;
import com.sadhana.im.dto.ImAppointmentTerminateRequest;
import com.sadhana.im.dto.ImDashboardResponse;
import com.sadhana.im.dto.ImDevoteeItemResponse;
import com.sadhana.im.dto.SevaAssignmentCreateRequest;
import com.sadhana.im.dto.SevaAssignmentUpdateRequest;
import com.sadhana.im.dto.SevaCatalogueCapacityRequest;
import com.sadhana.im.dto.SevaShortageItemResponse;
import com.sadhana.im.dto.SevaSlotUpdateRequest;
import com.sadhana.im.service.ImService;
import com.sadhana.im.service.ImV2Service;
import com.sadhana.security.AuthenticatedUser;
import com.sadhana.seva.dto.SevaAssignmentResponse;
import com.sadhana.seva.dto.SevaCatalogueItemResponse;
import com.sadhana.seva.dto.SevaChangeRequestResponse;
import com.sadhana.seva.dto.SevaCompletionResponse;
import com.sadhana.seva.dto.SevaRequestResponse;
import com.sadhana.seva.dto.SevaSlotResponse;
import com.sadhana.seva.entity.SevaRequestStatus;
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
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

/**
 * REST endpoints for IM Seva management and IM appointment lifecycle.
 */
@Validated
@RestController
@RequestMapping("/api/v1/im")
public class ImController {

    private final ImService imService;
    private final ImV2Service imV2Service;

    public ImController(ImService imService, ImV2Service imV2Service) {
        this.imService = imService;
        this.imV2Service = imV2Service;
    }

    @PreAuthorize("hasRole('IM')")
    @GetMapping("/dashboard")
    public ApiResponse<ImDashboardResponse> getDashboard(
            @AuthenticationPrincipal AuthenticatedUser currentUser
    ) {
        return ApiResponse.ok("Dashboard retrieved", imService.getDashboard(currentUser));
    }

    @PreAuthorize("hasRole('IM')")
    @GetMapping("/seva/requests")
    public ApiResponse<List<SevaRequestResponse>> listRequests(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(required = false) SevaRequestStatus status,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size
    ) {
        Page<SevaRequestResponse> result =
                imService.listRequests(currentUser, status, PageRequest.of(page, size));
        return ApiResponse.paginated("Records retrieved successfully", result);
    }

    @PreAuthorize("hasRole('IM')")
    @PostMapping("/seva/assignments")
    @ResponseStatus(HttpStatus.CREATED)
    public ApiResponse<SevaAssignmentResponse> createAssignment(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @Valid @RequestBody SevaAssignmentCreateRequest request
    ) {
        return ApiResponse.ok(
                "Operation completed successfully",
                imService.createAssignment(currentUser, request));
    }

    @PreAuthorize("hasRole('IM')")
    @PatchMapping("/seva/assignments/{id}")
    public ApiResponse<SevaAssignmentResponse> updateAssignment(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id,
            @Valid @RequestBody SevaAssignmentUpdateRequest request
    ) {
        return ApiResponse.ok(
                "Operation completed successfully",
                imService.updateAssignment(currentUser, id, request));
    }

    @PreAuthorize("hasRole('IM')")
    @GetMapping("/seva/slots")
    public ApiResponse<List<SevaSlotResponse>> listSlots(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size
    ) {
        Page<SevaSlotResponse> result = imService.listSlots(currentUser, PageRequest.of(page, size));
        return ApiResponse.paginated("Records retrieved successfully", result);
    }

    @PreAuthorize("hasRole('IM')")
    @PatchMapping("/seva/slots/{id}")
    public ApiResponse<SevaSlotResponse> updateSlot(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id,
            @Valid @RequestBody SevaSlotUpdateRequest request
    ) {
        return ApiResponse.ok("Seva slot updated", imService.updateSlot(currentUser, id, request));
    }

    @PreAuthorize("hasRole('IM')")
    @GetMapping("/seva/completions/pending")
    public ApiResponse<List<SevaCompletionResponse>> listPendingCompletions(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size
    ) {
        Page<SevaCompletionResponse> result =
                imService.listPendingCompletions(currentUser, PageRequest.of(page, size));
        return ApiResponse.paginated("Records retrieved successfully", result);
    }

    @PreAuthorize("hasRole('IM')")
    @PostMapping("/seva/completions/{id}/decision")
    public ApiResponse<SevaCompletionResponse> decideCompletion(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id,
            @Valid @RequestBody DecisionRequest decision
    ) {
        return ApiResponse.ok(
                "Operation completed successfully",
                imService.decideCompletion(currentUser, id, decision));
    }

    @PreAuthorize("hasRole('IM')")
    @GetMapping("/seva/change-requests")
    public ApiResponse<List<SevaChangeRequestResponse>> listChangeRequests(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size
    ) {
        Page<SevaChangeRequestResponse> result =
                imService.listChangeRequests(currentUser, PageRequest.of(page, size));
        return ApiResponse.paginated("Records retrieved successfully", result);
    }

    @PreAuthorize("hasRole('IM')")
    @PostMapping("/seva/change-requests/{id}/decision")
    public ApiResponse<SevaChangeRequestResponse> decideChangeRequest(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id,
            @Valid @RequestBody DecisionRequest decision
    ) {
        return ApiResponse.ok(
                "Operation completed successfully",
                imService.decideChangeRequest(currentUser, id, decision));
    }

    @PreAuthorize("hasRole('IM')")
    @GetMapping("/seva/shortages")
    public ApiResponse<List<SevaShortageItemResponse>> listShortages(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(required = false) LocalDate fromDate,
            @RequestParam(required = false) LocalDate toDate,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size
    ) {
        Page<SevaShortageItemResponse> result =
                imService.listShortages(currentUser, fromDate, toDate, PageRequest.of(page, size));
        return ApiResponse.paginated("Records retrieved successfully", result);
    }

    @GetMapping("/appointments/current")
    public ApiResponse<ImAppointmentResponse> getCurrentAppointment(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(required = false) UUID centreId
    ) {
        return ApiResponse.ok(
                "Operation completed successfully",
                imService.getCurrentAppointment(currentUser, centreId));
    }

    @GetMapping("/appointments/history")
    public ApiResponse<List<ImAppointmentResponse>> getAppointmentHistory(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(required = false) UUID centreId,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size
    ) {
        Page<ImAppointmentResponse> result =
                imService.getAppointmentHistory(currentUser, centreId, PageRequest.of(page, size));
        return ApiResponse.paginated("Records retrieved successfully", result);
    }

    @PreAuthorize("hasRole('PREACHER')")
    @PostMapping("/appointments")
    @ResponseStatus(HttpStatus.CREATED)
    public ApiResponse<ImAppointmentResponse> appointIm(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @Valid @RequestBody ImAppointmentCreateRequest request
    ) {
        return ApiResponse.ok(
                "IM appointed successfully",
                imService.appointIm(currentUser, request));
    }

    @PreAuthorize("hasRole('PREACHER')")
    @PostMapping("/appointments/{id}/terminate")
    public ApiResponse<ImAppointmentResponse> terminateAppointment(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id,
            @Valid @RequestBody(required = false) ImAppointmentTerminateRequest request
    ) {
        return ApiResponse.ok(
                "IM appointment terminated",
                imService.terminateAppointment(currentUser, id, request));
    }

    // --- IM v0.4.0 Endpoints ---

    @PreAuthorize("hasRole('IM')")
    @GetMapping("/seva/day")
    public ApiResponse<List<SevaAssignmentResponse>> getSevaDay(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(required = false) LocalDate date
    ) {
        return ApiResponse.ok("Daily Seva roster retrieved", imV2Service.getSevaDay(currentUser, date));
    }

    @PreAuthorize("hasRole('IM')")
    @DeleteMapping("/seva/assignments/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void releaseAssignment(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id
    ) {
        imV2Service.releaseAssignment(currentUser, id);
    }

    @PreAuthorize("hasRole('IM')")
    @GetMapping("/devotees")
    public ApiResponse<List<ImDevoteeItemResponse>> listCentreDevotees(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size
    ) {
        return ApiResponse.paginated("Records retrieved successfully",
                imV2Service.listCentreDevotees(currentUser, PageRequest.of(page, size)));
    }

    @PreAuthorize("hasRole('IM')")
    @PostMapping("/devotees/{id}/break/end")
    public ApiResponse<ImDevoteeItemResponse> endDevoteeBreak(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id
    ) {
        return ApiResponse.ok("Devotee break ended", imV2Service.endDevoteeBreak(currentUser, id));
    }

    @PreAuthorize("hasRole('IM')")
    @PostMapping("/seva/custom")
    @ResponseStatus(HttpStatus.CREATED)
    public ApiResponse<SevaCatalogueItemResponse> createCustomSeva(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @Valid @RequestBody CustomSevaCreateRequest request
    ) {
        return ApiResponse.ok("Custom Seva created", imV2Service.createCustomSeva(currentUser, request));
    }

    @PreAuthorize("hasRole('IM')")
    @PatchMapping("/seva/custom/{id}")
    public ApiResponse<SevaCatalogueItemResponse> updateCustomSeva(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id,
            @Valid @RequestBody CustomSevaUpdateRequest request
    ) {
        return ApiResponse.ok("Custom Seva updated", imV2Service.updateCustomSeva(currentUser, id, request));
    }

    @PreAuthorize("hasRole('IM')")
    @DeleteMapping("/seva/custom/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void deleteCustomSeva(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id
    ) {
        imV2Service.deleteCustomSeva(currentUser, id);
    }

    @PreAuthorize("hasRole('IM')")
    @PatchMapping("/seva/catalogue/{id}")
    public ApiResponse<SevaCatalogueItemResponse> updateCatalogueCapacity(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id,
            @Valid @RequestBody SevaCatalogueCapacityRequest request
    ) {
        return ApiResponse.ok("Seva capacity updated",
                imV2Service.updateCatalogueCapacity(currentUser, id, request));
    }

    @PreAuthorize("hasRole('IM')")
    @PostMapping("/appointments/resign")
    public ApiResponse<ImAppointmentResponse> resignAsIm(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @Valid @RequestBody(required = false) ImAppointmentTerminateRequest request
    ) {
        return ApiResponse.ok("IM appointment resigned", imV2Service.resignAsIm(currentUser, request));
    }
}
