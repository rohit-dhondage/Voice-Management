
package com.sadhana.seva.Controller;

import com.sadhana.common.dto.DecisionRequest;
import com.sadhana.common.response.ApiResponse;
import com.sadhana.security.AuthenticatedUser;
import com.sadhana.seva.dto.ReplacementCandidateResponse;
import com.sadhana.seva.dto.ReplacementRequestCreate;
import com.sadhana.seva.dto.SevaAssignmentChangeCreateRequest;
import com.sadhana.seva.dto.SevaAssignmentResponse;
import com.sadhana.seva.dto.SevaAvailabilityItemResponse;
import com.sadhana.seva.dto.SevaBookingRequest;
import com.sadhana.seva.dto.SevaCatalogueItemResponse;
import com.sadhana.seva.dto.SevaChangeRequestResponse;
import com.sadhana.seva.dto.SevaCompletionReportRequest;
import com.sadhana.seva.dto.SevaCompletionResponse;
import com.sadhana.seva.dto.SevaReplacementResponse;
import com.sadhana.seva.dto.SevaRequestCreate;
import com.sadhana.seva.dto.SevaRequestResponse;
import com.sadhana.seva.dto.SevaRequestUpdate;
import com.sadhana.seva.dto.SevaSlotResponse;
import com.sadhana.seva.dto.SevaWeekStatusResponse;
import com.sadhana.seva.dto.WeeklySevaProgressResponse;
import com.sadhana.seva.dto.WeeklySevaRosterResponse;
import com.sadhana.seva.service.SevaService;
import com.sadhana.seva.service.SevaV2Service;
import com.sadhana.user.dto.AuditHistoryItemResponse;

import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;

import org.springframework.data.domain.PageRequest;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

@RestController
@Validated
@RequestMapping("/api/v1/seva")
public class SevaController {

    private final SevaService sevaService;
    private final SevaV2Service sevaV2Service;

    public SevaController(SevaService sevaService, SevaV2Service sevaV2Service) {
        this.sevaService = sevaService;
        this.sevaV2Service = sevaV2Service;
    }

    // 1. Get Seva catalogue
    @GetMapping("/catalogue")
    public ApiResponse<List<SevaCatalogueItemResponse>> listCatalogue(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
        return ApiResponse.paginated(
                "Records retrieved successfully",
                sevaService.listCatalogue(
                        currentUser.centreId(),
                        PageRequest.of(page, size)));
    }

    // 2. Get available Seva slots
    @GetMapping("/slots")
    public ApiResponse<List<SevaSlotResponse>> listSlots(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
        return ApiResponse.paginated(
                "Records retrieved successfully",
                sevaService.listSlots(
                        currentUser.centreId(),
                        PageRequest.of(page, size)));
    }

    // 3. Submit a Seva request
    @PostMapping("/requests")
    @ResponseStatus(HttpStatus.CREATED)
    public ApiResponse<SevaRequestResponse> submitRequest(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @Valid @RequestBody SevaRequestCreate request) {
        return ApiResponse.ok(
                "Operation completed successfully",
                sevaService.submitRequest(currentUser, request));
    }

    // 4. Get my Seva requests
    @GetMapping("/requests/me")
    public ApiResponse<List<SevaRequestResponse>> listMyRequests(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
        return ApiResponse.paginated(
                "Records retrieved successfully",
                sevaService.listMyRequests(
                        currentUser.userId(),
                        PageRequest.of(page, size)));
    }

    // 5. Update my Seva request
    @PatchMapping("/requests/{id}")
    public ApiResponse<SevaRequestResponse> updateMyRequest(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id,
            @Valid @RequestBody SevaRequestUpdate request) {
        return ApiResponse.ok(
                "Operation completed successfully",
                sevaService.updateMyRequest(currentUser, id, request));
    }

    // 6. Withdraw my Seva request
    @DeleteMapping("/requests/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void withdrawMyRequest(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id) {
        sevaService.withdrawMyRequest(currentUser, id);
    }

    // 7. Get Seva request history
    @GetMapping("/requests/{id}/history")
    public ApiResponse<List<AuditHistoryItemResponse>> getRequestHistory(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id) {
        return ApiResponse.ok(
                "History retrieved successfully",
                sevaService.getRequestHistory(currentUser, id));
    }

    // 8. Get weekly Seva roster
    @GetMapping("/roster/weekly")
    public ApiResponse<WeeklySevaRosterResponse> getWeeklyRoster(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(required = false) LocalDate weekStartDate) {
        return ApiResponse.ok(
                "Weekly roster retrieved",
                sevaService.getWeeklyRoster(
                        currentUser.centreId(),
                        weekStartDate));
    }

    // 9. Get my Seva assignments
    @GetMapping("/assignments/me")
    public ApiResponse<List<SevaAssignmentResponse>> listMyAssignments(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
        return ApiResponse.paginated(
                "Records retrieved successfully",
                sevaService.listMyAssignments(
                        currentUser.userId(),
                        PageRequest.of(page, size)));
    }

    // 10. Get assignment details
    @GetMapping("/assignments/{id}")
    public ApiResponse<SevaAssignmentResponse> getAssignmentDetails(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id) {
        return ApiResponse.ok(
                "Operation completed successfully",
                sevaService.getAssignmentDetails(currentUser, id));
    }

    // 11. Get assignment history
    @GetMapping("/assignments/{id}/history")
    public ApiResponse<List<AuditHistoryItemResponse>> getAssignmentHistory(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id) {
        return ApiResponse.ok(
                "History retrieved successfully",
                sevaService.getAssignmentHistory(currentUser, id));
    }

    // 12. Request assignment change
    @PostMapping("/assignments/{id}/change-requests")
    @ResponseStatus(HttpStatus.CREATED)
    public ApiResponse<SevaChangeRequestResponse> requestAssignmentChange(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id,
            @Valid @RequestBody SevaAssignmentChangeCreateRequest request) {
        return ApiResponse.ok(
                "Operation completed successfully",
                sevaService.requestAssignmentChange(currentUser, id, request));
    }

    // 13. Report Seva completion
    @PostMapping("/assignments/{id}/completion")
    @ResponseStatus(HttpStatus.CREATED)
    public ApiResponse<SevaCompletionResponse> reportCompletion(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id,
            @Valid @RequestBody SevaCompletionReportRequest request) {
        return ApiResponse.ok(
                "Operation completed successfully",
                sevaService.reportCompletion(currentUser, id, request));
    }

    // 14. Get my Seva completion reports
    @GetMapping("/completions/me")
    public ApiResponse<List<SevaCompletionResponse>> listMyCompletions(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
        return ApiResponse.paginated(
                "Records retrieved successfully",
                sevaService.listMyCompletions(
                        currentUser.userId(),
                        PageRequest.of(page, size)));
    }

    // --- Seva v2 Endpoints (Direct Booking & Replacement) ---

    @GetMapping("/weeks/{weekStartDate}/status")
    public ApiResponse<SevaWeekStatusResponse> getWeekStatus(@PathVariable LocalDate weekStartDate) {
        return ApiResponse.ok("Seva week status retrieved", sevaV2Service.getWeekStatus(weekStartDate));
    }

    @GetMapping("/availability")
    public ApiResponse<List<SevaAvailabilityItemResponse>> getAvailability(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(required = false) LocalDate date) {
        return ApiResponse.ok("Seva availability retrieved", sevaV2Service.getAvailability(currentUser, date));
    }

    @PostMapping("/bookings")
    @ResponseStatus(HttpStatus.CREATED)
    public ApiResponse<SevaAssignmentResponse> bookSeva(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @Valid @RequestBody SevaBookingRequest request) {
        return ApiResponse.ok("Seva booked successfully", sevaV2Service.bookSeva(currentUser, request));
    }

    @GetMapping("/me/weekly-progress")
    public ApiResponse<WeeklySevaProgressResponse> getMyWeeklyProgress(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(required = false) LocalDate weekStartDate) {
        return ApiResponse.ok("Weekly Seva progress retrieved",
                sevaV2Service.getMyWeeklyProgress(currentUser, weekStartDate));
    }

    @GetMapping("/assignments/{id}/replacement-candidates")
    public ApiResponse<List<ReplacementCandidateResponse>> getReplacementCandidates(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id) {
        return ApiResponse.ok("Replacement candidates retrieved",
                sevaV2Service.getReplacementCandidates(currentUser, id));
    }

    @PostMapping("/assignments/{id}/replacement-requests")
    @ResponseStatus(HttpStatus.CREATED)
    public ApiResponse<SevaReplacementResponse> createReplacementRequest(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id,
            @Valid @RequestBody ReplacementRequestCreate request) {
        return ApiResponse.ok("Replacement request sent",
                sevaV2Service.createReplacementRequest(currentUser, id, request));
    }

    @GetMapping("/replacement-requests/incoming")
    public ApiResponse<List<SevaReplacementResponse>> listIncomingReplacements(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
        return ApiResponse.paginated("Incoming replacement requests retrieved",
                sevaV2Service.listIncomingReplacements(currentUser, PageRequest.of(page, size)));
    }

    @GetMapping("/replacement-requests/outgoing")
    public ApiResponse<List<SevaReplacementResponse>> listOutgoingReplacements(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
        return ApiResponse.paginated("Outgoing replacement requests retrieved",
                sevaV2Service.listOutgoingReplacements(currentUser, PageRequest.of(page, size)));
    }

    @PostMapping("/replacement-requests/{id}/decision")
    public ApiResponse<SevaReplacementResponse> decideReplacementRequest(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id,
            @Valid @RequestBody DecisionRequest decision) {
        return ApiResponse.ok("Replacement decision recorded",
                sevaV2Service.decideReplacementRequest(currentUser, id, decision));
    }

    @PostMapping("/replacement-requests/{id}/cancel")
    public ApiResponse<SevaReplacementResponse> cancelReplacementRequest(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id) {
        return ApiResponse.ok("Replacement request cancelled",
                sevaV2Service.cancelReplacementRequest(currentUser, id));
    }
}
