package com.sadhana.leaderboard.service;

import com.sadhana.common.exception.BadRequestException;
import com.sadhana.common.exception.BusinessConflictException;
import com.sadhana.common.exception.ForbiddenOperationException;
import com.sadhana.common.exception.ResourceNotFoundException;
import com.sadhana.common.util.IstTimeUtil;
import com.sadhana.group.entity.SadhanaGroup;
import com.sadhana.group.repository.SadhanaGroupRepository;
import com.sadhana.leaderboard.dto.LeaderboardEntryResponse;
import com.sadhana.leaderboard.dto.LeaderboardMetricType;
import com.sadhana.leaderboard.dto.LeaderboardResponse;
import com.sadhana.leaderboard.dto.MyLeaderboardResponse;
import com.sadhana.sadhana.entity.SadhanaActivity;
import com.sadhana.sadhana.entity.SadhanaCategory;
import com.sadhana.sadhana.entity.SadhanaEntry;
import com.sadhana.sadhana.repository.SadhanaActivityRepository;
import com.sadhana.sadhana.repository.SadhanaEntryRepository;
import com.sadhana.sadhana.service.SadhanaScoringSpec;
import com.sadhana.security.AuthenticatedUser;
import com.sadhana.user.entity.AccountStatus;
import com.sadhana.user.entity.User;
import com.sadhana.user.repository.UserRepository;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.time.YearMonth;
import java.time.format.DateTimeParseException;
import java.time.temporal.ChronoUnit;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;

@Service
@Transactional(readOnly = true)
public class LeaderboardServiceImpl implements LeaderboardService {

    private static final int DEFAULT_TOP_RANK_LIMIT = 5;

    private final SadhanaEntryRepository entryRepository;
    private final SadhanaActivityRepository activityRepository;
    private final SadhanaScoringSpec scoringSpec;
    private final UserRepository userRepository;
    private final SadhanaGroupRepository groupRepository;

    public LeaderboardServiceImpl(
            SadhanaEntryRepository entryRepository,
            SadhanaActivityRepository activityRepository,
            SadhanaScoringSpec scoringSpec,
            UserRepository userRepository,
            SadhanaGroupRepository groupRepository
    ) {
        this.entryRepository = entryRepository;
        this.activityRepository = activityRepository;
        this.scoringSpec = scoringSpec;
        this.userRepository = userRepository;
        this.groupRepository = groupRepository;
    }

    @Override
    public LeaderboardResponse getWeeklyGroup(
            AuthenticatedUser actor, UUID groupId, LocalDate weekStartDate,
            LeaderboardMetricType metricType, boolean full, Pageable pageable) {
        enforceFullRankingPermission(actor, full);
        SadhanaGroup group = resolveTargetGroup(actor.userId(), groupId);
        LocalDate weekStart = resolveCompletedWeekStart(weekStartDate);
        LocalDate weekEnd = IstTimeUtil.weekEndSunday(weekStart);

        List<LeaderboardEntryResponse> ranked = computeWeeklyRankings(
                actor.centreId(), weekStart, group.getCode(), metricType);

        return new LeaderboardResponse(
                "WEEKLY_GROUP",
                weekStart + " to " + weekEnd,
                group.getId(),
                sliceEntries(ranked, full, pageable));
    }

    @Override
    public LeaderboardResponse getWeeklyCombined(
            AuthenticatedUser actor, LocalDate weekStartDate,
            LeaderboardMetricType metricType, boolean full, Pageable pageable) {
        enforceFullRankingPermission(actor, full);
        LocalDate weekStart = resolveCompletedWeekStart(weekStartDate);
        LocalDate weekEnd = IstTimeUtil.weekEndSunday(weekStart);

        List<LeaderboardEntryResponse> ranked = computeWeeklyRankings(
                actor.centreId(), weekStart, null, metricType);

        return new LeaderboardResponse(
                "WEEKLY_COMBINED",
                weekStart + " to " + weekEnd,
                null,
                sliceEntries(ranked, full, pageable));
    }

    @Override
    public LeaderboardResponse getMonthlyGroup(
            AuthenticatedUser actor, UUID groupId, String month,
            LeaderboardMetricType metricType, boolean full, Pageable pageable) {
        enforceFullRankingPermission(actor, full);
        SadhanaGroup group = resolveTargetGroup(actor.userId(), groupId);
        YearMonth ym = parseYearMonthOrCurrent(month);

        List<LeaderboardEntryResponse> ranked = computeMonthlyRankings(
                actor.centreId(), ym, group.getCode(), metricType);

        return new LeaderboardResponse(
                "MONTHLY_GROUP",
                ym.toString(),
                group.getId(),
                sliceEntries(ranked, full, pageable));
    }

    @Override
    public LeaderboardResponse getMonthlyCombined(
            AuthenticatedUser actor, String month,
            LeaderboardMetricType metricType, boolean full, Pageable pageable) {
        enforceFullRankingPermission(actor, full);
        YearMonth ym = parseYearMonthOrCurrent(month);

        List<LeaderboardEntryResponse> ranked = computeMonthlyRankings(
                actor.centreId(), ym, null, metricType);

        return new LeaderboardResponse(
                "MONTHLY_COMBINED",
                ym.toString(),
                null,
                sliceEntries(ranked, full, pageable));
    }

    @Override
    public MyLeaderboardResponse getMyRankings(AuthenticatedUser actor, LeaderboardMetricType metricType) {
        LeaderboardMetricType effectiveMetric = metricType != null ? metricType : LeaderboardMetricType.PERCENTAGE;
        User me = userRepository.findWithDetailsById(actor.userId())
                .orElseThrow(() -> new ResourceNotFoundException("User", actor.userId()));
        if (me.getGroup() == null) {
            return new MyLeaderboardResponse(null, null, null, null);
        }

        LocalDate lastCompletedWeek = resolveCompletedWeekStart(null);
        YearMonth currentMonth = YearMonth.from(IstTimeUtil.todayIst());
        String myGroupCode = me.getGroup().getCode();

        LeaderboardEntryResponse weeklyGroup = findUserEntry(
                computeWeeklyRankings(actor.centreId(), lastCompletedWeek, myGroupCode, effectiveMetric),
                me.getId());
        LeaderboardEntryResponse weeklyCombined = findUserEntry(
                computeWeeklyRankings(actor.centreId(), lastCompletedWeek, null, effectiveMetric),
                me.getId());
        LeaderboardEntryResponse monthlyGroup = findUserEntry(
                computeMonthlyRankings(actor.centreId(), currentMonth, myGroupCode, effectiveMetric),
                me.getId());
        LeaderboardEntryResponse monthlyCombined = findUserEntry(
                computeMonthlyRankings(actor.centreId(), currentMonth, null, effectiveMetric),
                me.getId());

        return new MyLeaderboardResponse(weeklyGroup, weeklyCombined, monthlyGroup, monthlyCombined);
    }

    private List<LeaderboardEntryResponse> computeWeeklyRankings(
            UUID centreId, LocalDate weekStart, String groupCodeFilter, LeaderboardMetricType metricType) {
        List<SadhanaEntry> entries = entryRepository
                .findByCentreIdAndLockedTrueAndWeekStartDate(centreId, weekStart);

        if (groupCodeFilter != null) {
            entries = entries.stream()
                    .filter(e -> groupCodeFilter.equalsIgnoreCase(e.getGroupCode()))
                    .toList();
        }

        Map<UUID, List<SadhanaEntry>> byUser = entries.stream()
                .collect(Collectors.groupingBy(SadhanaEntry::getUserId));

        if (metricType == LeaderboardMetricType.CONSISTENCY) {
            Map<UUID, Double> consistencyByUser = byUser.entrySet().stream()
                    .collect(Collectors.toMap(
                            Map.Entry::getKey,
                            e -> (e.getValue().stream().map(SadhanaEntry::getEntryDate).distinct().count() * 100.0) / 7.0));
            return assignCompetitionRanks(consistencyByUser);
        }

        Map<String, SadhanaCategory> categoryByCode = loadCategoryMap();
        Map<UUID, Double> scoreByUser = byUser.entrySet().stream()
                .collect(Collectors.toMap(
                        Map.Entry::getKey,
                        e -> {
                            String grp = e.getValue().get(0).getGroupCode();
                            return scoringSpec.computeFinalWeeklyPercentage(
                                    scoringSpec.buildCategorySummaries(grp, e.getValue(), categoryByCode));
                        }));

        return assignCompetitionRanks(scoreByUser);
    }

    private List<LeaderboardEntryResponse> computeMonthlyRankings(
            UUID centreId, YearMonth ym, String groupCodeFilter, LeaderboardMetricType metricType) {
        LocalDate monthStart = ym.atDay(1);
        LocalDate monthEnd = ym.atEndOfMonth();

        List<SadhanaEntry> lockedEntries = entryRepository
                .findByCentreIdAndLockedTrueAndEntryDateBetween(centreId, monthStart, monthEnd);

        if (groupCodeFilter != null) {
            lockedEntries = lockedEntries.stream()
                    .filter(e -> groupCodeFilter.equalsIgnoreCase(e.getGroupCode()))
                    .toList();
        }

        if (metricType == LeaderboardMetricType.CONSISTENCY) {
            LocalDate todayIst = IstTimeUtil.todayIst();
            LocalDate effectiveEnd = monthEnd.isAfter(todayIst) ? todayIst : monthEnd;
            long eligibleDays = Math.max(1L, ChronoUnit.DAYS.between(monthStart, effectiveEnd) + 1);
            Map<UUID, Double> consistencyByUser = lockedEntries.stream()
                    .collect(Collectors.groupingBy(SadhanaEntry::getUserId))
                    .entrySet().stream()
                    .collect(Collectors.toMap(
                            Map.Entry::getKey,
                            e -> (e.getValue().stream().map(SadhanaEntry::getEntryDate).distinct().count() * 100.0)
                                    / eligibleDays));
            return assignCompetitionRanks(consistencyByUser);
        }

        Map<String, SadhanaCategory> categoryByCode = loadCategoryMap();
        // Option A: Average of permanently locked weekly final percentages (missing weeks excluded)
        Map<UUID, Map<LocalDate, List<SadhanaEntry>>> weeklyByUser = lockedEntries.stream()
                .collect(Collectors.groupingBy(
                        SadhanaEntry::getUserId,
                        Collectors.groupingBy(SadhanaEntry::getWeekStartDate)));

        Map<UUID, Double> monthlyAvgByUser = weeklyByUser.entrySet().stream()
                .filter(e -> !e.getValue().isEmpty())
                .collect(Collectors.toMap(
                        Map.Entry::getKey,
                        e -> e.getValue().values().stream()
                                .mapToDouble(weekEntries -> {
                                    String grp = weekEntries.get(0).getGroupCode();
                                    return scoringSpec.computeFinalWeeklyPercentage(
                                            scoringSpec.buildCategorySummaries(grp, weekEntries, categoryByCode));
                                })
                                .average()
                                .orElse(0.0)));

        return assignCompetitionRanks(monthlyAvgByUser);
    }

    private Map<String, SadhanaCategory> loadCategoryMap() {
        return activityRepository.findByActiveTrueOrderByDisplayOrderAsc().stream()
                .collect(Collectors.toMap(SadhanaActivity::getCode, SadhanaActivity::getCategory));
    }

    /**
     * Competition ranking (1, 2, 2, 4): equal scores share the exact same rank.
     * Secondary sort by uniqueId is for stable display ordering only and never alters rank.
     */
    private List<LeaderboardEntryResponse> assignCompetitionRanks(Map<UUID, Double> scoreByUser) {
        if (scoreByUser.isEmpty()) {
            return List.of();
        }

        Map<UUID, User> usersById = userRepository.findAllById(scoreByUser.keySet()).stream()
                .filter(u -> u.getAccountStatus() == AccountStatus.ACTIVE)
                .collect(Collectors.toMap(User::getId, u -> u));

        record ScoredUser(User user, double roundedScore) {
        }

        List<ScoredUser> sorted = scoreByUser.entrySet().stream()
                .filter(e -> usersById.containsKey(e.getKey()))
                .map(e -> new ScoredUser(usersById.get(e.getKey()), roundTwoDecimals(e.getValue())))
                .sorted(Comparator.comparingDouble(ScoredUser::roundedScore).reversed()
                        .thenComparing(s -> s.user().getUniqueId()))
                .toList();

        List<LeaderboardEntryResponse> ranked = new ArrayList<>(sorted.size());
        int currentRank = 0;
        Double previousScore = null;

        for (int i = 0; i < sorted.size(); i++) {
            ScoredUser item = sorted.get(i);
            if (previousScore == null || Double.compare(item.roundedScore(), previousScore) != 0) {
                currentRank = i + 1;
                previousScore = item.roundedScore();
            }
            User u = item.user();
            ranked.add(new LeaderboardEntryResponse(
                    currentRank,
                    u.getId(),
                    u.getUniqueId(),
                    u.getFullName(),
                    u.getGroup() != null ? u.getGroup().getId() : null,
                    u.getGroup() != null ? u.getGroup().getName() : null,
                    item.roundedScore()
            ));
        }

        return ranked;
    }

    private List<LeaderboardEntryResponse> sliceEntries(
            List<LeaderboardEntryResponse> ranked, boolean full, Pageable pageable) {
        if (!full) {
            // Top 5 by default, including all tied entries if a tie crosses rank 5
            return ranked.stream()
                    .filter(e -> e.rank() <= DEFAULT_TOP_RANK_LIMIT)
                    .toList();
        }
        int start = (int) pageable.getOffset();
        if (start >= ranked.size()) {
            return List.of();
        }
        int end = Math.min(start + pageable.getPageSize(), ranked.size());
        return ranked.subList(start, end);
    }

    private void enforceFullRankingPermission(AuthenticatedUser actor, boolean full) {
        if (full && !"PREACHER".equals(actor.role())) {
            throw new ForbiddenOperationException(
                    "FULL_RANKING_FORBIDDEN",
                    "Only authorised preachers may view full leaderboard rankings.");
        }
    }

    private SadhanaGroup resolveTargetGroup(UUID userId, UUID groupId) {
        if (groupId != null) {
            return groupRepository.findByIdAndActiveTrue(groupId)
                    .orElseThrow(() -> new ResourceNotFoundException("SadhanaGroup", groupId));
        }
        User user = userRepository.findWithDetailsById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User", userId));
        if (user.getGroup() == null) {
            throw new BusinessConflictException(
                    "GROUP_NOT_ASSIGNED", "User does not belong to a Sadhana group.");
        }
        return user.getGroup();
    }

    private LocalDate resolveCompletedWeekStart(LocalDate requestedWeekStart) {
        if (requestedWeekStart != null) {
            return IstTimeUtil.weekStartMonday(requestedWeekStart);
        }
        return IstTimeUtil.weekStartMonday(IstTimeUtil.todayIst()).minusWeeks(1);
    }

    private YearMonth parseYearMonthOrCurrent(String month) {
        if (month == null || month.isBlank()) {
            return YearMonth.from(IstTimeUtil.todayIst());
        }
        try {
            return YearMonth.parse(month.trim());
        } catch (DateTimeParseException ex) {
            throw new BadRequestException("INVALID_MONTH_FORMAT", "Month must be in YYYY-MM format.");
        }
    }

    private LeaderboardEntryResponse findUserEntry(List<LeaderboardEntryResponse> entries, UUID userId) {
        return entries.stream()
                .filter(e -> e.userId().equals(userId))
                .findFirst()
                .orElse(null);
    }

    private double roundTwoDecimals(double value) {
        return Math.round(value * 100.0) / 100.0;
    }
}
