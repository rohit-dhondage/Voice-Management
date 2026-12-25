package com.sadhana.leaderboard.controller;

import com.sadhana.common.response.ApiResponse;
import com.sadhana.leaderboard.dto.LeaderboardMetricType;
import com.sadhana.leaderboard.dto.LeaderboardResponse;
import com.sadhana.leaderboard.dto.MyLeaderboardResponse;
import com.sadhana.leaderboard.service.LeaderboardService;
import com.sadhana.security.AuthenticatedUser;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import org.springframework.data.domain.PageRequest;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.time.LocalDate;
import java.util.UUID;

/**
 * REST endpoints for the 10 weekly/monthly group and combined Sadhana leaderboards.
 */
@Validated
@RestController
@RequestMapping("/api/v1/leaderboards")
public class LeaderboardController {

    private final LeaderboardService leaderboardService;

    public LeaderboardController(LeaderboardService leaderboardService) {
        this.leaderboardService = leaderboardService;
    }

    @GetMapping("/weekly/group")
    public ApiResponse<LeaderboardResponse> getWeeklyGroup(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(required = false) UUID groupId,
            @RequestParam(required = false) LocalDate weekStartDate,
            @RequestParam(defaultValue = "PERCENTAGE") LeaderboardMetricType metricType,
            @RequestParam(defaultValue = "false") boolean full,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size
    ) {
        return ApiResponse.ok("Leaderboard retrieved",
                leaderboardService.getWeeklyGroup(
                        currentUser, groupId, weekStartDate, metricType, full, PageRequest.of(page, size)));
    }

    @GetMapping("/weekly/combined")
    public ApiResponse<LeaderboardResponse> getWeeklyCombined(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(required = false) LocalDate weekStartDate,
            @RequestParam(defaultValue = "PERCENTAGE") LeaderboardMetricType metricType,
            @RequestParam(defaultValue = "false") boolean full,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size
    ) {
        return ApiResponse.ok("Leaderboard retrieved",
                leaderboardService.getWeeklyCombined(
                        currentUser, weekStartDate, metricType, full, PageRequest.of(page, size)));
    }

    @GetMapping("/monthly/group")
    public ApiResponse<LeaderboardResponse> getMonthlyGroup(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(required = false) UUID groupId,
            @RequestParam(required = false) String month,
            @RequestParam(defaultValue = "PERCENTAGE") LeaderboardMetricType metricType,
            @RequestParam(defaultValue = "false") boolean full,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size
    ) {
        return ApiResponse.ok("Leaderboard retrieved",
                leaderboardService.getMonthlyGroup(
                        currentUser, groupId, month, metricType, full, PageRequest.of(page, size)));
    }

    @GetMapping("/monthly/combined")
    public ApiResponse<LeaderboardResponse> getMonthlyCombined(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(required = false) String month,
            @RequestParam(defaultValue = "PERCENTAGE") LeaderboardMetricType metricType,
            @RequestParam(defaultValue = "false") boolean full,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size
    ) {
        return ApiResponse.ok("Leaderboard retrieved",
                leaderboardService.getMonthlyCombined(
                        currentUser, month, metricType, full, PageRequest.of(page, size)));
    }

    @GetMapping("/me")
    public ApiResponse<MyLeaderboardResponse> getMyRankings(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(defaultValue = "PERCENTAGE") LeaderboardMetricType metricType
    ) {
        return ApiResponse.ok("Rankings retrieved", leaderboardService.getMyRankings(currentUser, metricType));
    }
}
