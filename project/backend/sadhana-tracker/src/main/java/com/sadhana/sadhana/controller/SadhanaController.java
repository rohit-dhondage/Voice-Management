package com.sadhana.sadhana.controller;

import com.sadhana.common.response.ApiResponse;
import com.sadhana.sadhana.dto.AnalyticsPeriod;
import com.sadhana.sadhana.dto.SadhanaActivityDefinitionResponse;
import com.sadhana.sadhana.dto.SadhanaAnalyticsResponse;
import com.sadhana.sadhana.dto.SadhanaEntryCorrectRequest;
import com.sadhana.sadhana.dto.SadhanaEntryCreateRequest;
import com.sadhana.sadhana.dto.SadhanaEntryResponse;
import com.sadhana.sadhana.dto.SadhanaScoreSummaryResponse;
import com.sadhana.sadhana.dto.SadhanaStatsResponse;
import com.sadhana.sadhana.dto.SadhanaWeekResponse;
import com.sadhana.sadhana.service.SadhanaAnalyticsService;
import com.sadhana.sadhana.service.SadhanaService;
import com.sadhana.security.AuthenticatedUser;
import com.sadhana.user.dto.AuditHistoryItemResponse;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.validation.annotation.Validated;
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
 * REST endpoints for Sadhana tracking, backend scoring, and pre-lock corrections.
 * Historical Sadhana entries can never be deleted (no DELETE endpoint).
 */
@Validated
@RestController
@RequestMapping("/api/v1/sadhana")
public class SadhanaController {

    private final SadhanaService sadhanaService;
    private final SadhanaAnalyticsService sadhanaAnalyticsService;

    public SadhanaController(
            SadhanaService sadhanaService,
            SadhanaAnalyticsService sadhanaAnalyticsService
    ) {
        this.sadhanaService = sadhanaService;
        this.sadhanaAnalyticsService = sadhanaAnalyticsService;
    }

    @GetMapping("/activities")
    public ApiResponse<List<SadhanaActivityDefinitionResponse>> listActivities(
            @AuthenticationPrincipal AuthenticatedUser currentUser
    ) {
        return ApiResponse.ok("Sadhana activities retrieved", sadhanaService.listActivities(currentUser.userId()));
    }

    @GetMapping("/me/current-week")
    public ApiResponse<SadhanaWeekResponse> getCurrentWeek(
            @AuthenticationPrincipal AuthenticatedUser currentUser
    ) {
        return ApiResponse.ok("Sadhana week retrieved", sadhanaService.getCurrentWeek(currentUser.userId()));
    }

    @GetMapping("/me/weeks/{weekStartDate}")
    public ApiResponse<SadhanaWeekResponse> getWeek(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable LocalDate weekStartDate
    ) {
        return ApiResponse.ok(
                "Sadhana week retrieved",
                sadhanaService.getWeek(currentUser.userId(), weekStartDate));
    }

    @PostMapping("/me/entries")
    @ResponseStatus(HttpStatus.CREATED)
    public ApiResponse<SadhanaEntryResponse> submitEntry(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @Valid @RequestBody SadhanaEntryCreateRequest request
    ) {
        return ApiResponse.ok(
                "Sadhana entry saved",
                sadhanaService.submitEntry(currentUser.userId(), request));
    }

    @PatchMapping("/me/entries/{id}")
    public ApiResponse<SadhanaEntryResponse> correctEntry(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id,
            @Valid @RequestBody SadhanaEntryCorrectRequest request
    ) {
        return ApiResponse.ok(
                "Sadhana entry corrected and audit history recorded",
                sadhanaService.correctEntry(currentUser.userId(), id, request));
    }

    @GetMapping("/me/entries/{id}/audit-history")
    public ApiResponse<List<AuditHistoryItemResponse>> getEntryAuditHistory(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id
    ) {
        return ApiResponse.ok(
                "Sadhana entry audit history retrieved",
                sadhanaService.getEntryAuditHistory(id, currentUser));
    }

    @GetMapping("/me/history")
    public ApiResponse<List<SadhanaEntryResponse>> getHistory(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(required = false) LocalDate fromDate,
            @RequestParam(required = false) LocalDate toDate,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size
    ) {
        Page<SadhanaEntryResponse> result =
                sadhanaService.getHistory(currentUser.userId(), fromDate, toDate, PageRequest.of(page, size));
        return ApiResponse.paginated("Records retrieved successfully", result);
    }

    @GetMapping("/me/score-summary")
    public ApiResponse<SadhanaScoreSummaryResponse> getScoreSummary(
            @AuthenticationPrincipal AuthenticatedUser currentUser
    ) {
        return ApiResponse.ok(
                "Score summary retrieved",
                sadhanaService.getScoreSummary(currentUser.userId()));
    }

    @GetMapping("/me/stats")
    public ApiResponse<SadhanaStatsResponse> getMyStats(
            @AuthenticationPrincipal AuthenticatedUser currentUser
    ) {
        return ApiResponse.ok("Sadhana stats retrieved", sadhanaService.getMyStats(currentUser.userId()));
    }

    @GetMapping("/me/analytics")
    public ApiResponse<SadhanaAnalyticsResponse> getMyAnalytics(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(defaultValue = "EIGHT_WEEKS") AnalyticsPeriod period
    ) {
        return ApiResponse.ok(
                "Sadhana analytics retrieved",
                sadhanaAnalyticsService.getAnalytics(currentUser.userId(), period));
    }
}
