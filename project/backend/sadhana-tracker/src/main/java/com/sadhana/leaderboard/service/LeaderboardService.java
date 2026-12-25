package com.sadhana.leaderboard.service;

import com.sadhana.leaderboard.dto.LeaderboardMetricType;
import com.sadhana.leaderboard.dto.LeaderboardResponse;
import com.sadhana.leaderboard.dto.MyLeaderboardResponse;
import com.sadhana.security.AuthenticatedUser;
import org.springframework.data.domain.Pageable;

import java.time.LocalDate;
import java.util.UUID;

public interface LeaderboardService {

    LeaderboardResponse getWeeklyGroup(
            AuthenticatedUser actor, UUID groupId, LocalDate weekStartDate,
            LeaderboardMetricType metricType, boolean full, Pageable pageable);

    LeaderboardResponse getWeeklyCombined(
            AuthenticatedUser actor, LocalDate weekStartDate,
            LeaderboardMetricType metricType, boolean full, Pageable pageable);

    LeaderboardResponse getMonthlyGroup(
            AuthenticatedUser actor, UUID groupId, String month,
            LeaderboardMetricType metricType, boolean full, Pageable pageable);

    LeaderboardResponse getMonthlyCombined(
            AuthenticatedUser actor, String month,
            LeaderboardMetricType metricType, boolean full, Pageable pageable);

    MyLeaderboardResponse getMyRankings(AuthenticatedUser actor, LeaderboardMetricType metricType);
}
