package com.sadhana.sadhana.service;

import com.sadhana.common.exception.ResourceNotFoundException;
import com.sadhana.common.util.IstTimeUtil;
import com.sadhana.sadhana.dto.AnalyticsPeriod;
import com.sadhana.sadhana.dto.SadhanaAnalyticsResponse;
import com.sadhana.sadhana.dto.SadhanaAnalyticsResponse.ActivityRow;
import com.sadhana.sadhana.dto.SadhanaAnalyticsResponse.DailyPoint;
import com.sadhana.sadhana.dto.SadhanaAnalyticsResponse.DayActivityInsight;
import com.sadhana.sadhana.dto.SadhanaAnalyticsResponse.DistributionBucket;
import com.sadhana.sadhana.dto.SadhanaAnalyticsResponse.Insight;
import com.sadhana.sadhana.dto.SadhanaAnalyticsResponse.KpiData;
import com.sadhana.sadhana.dto.SadhanaAnalyticsResponse.MonthlyPoint;
import com.sadhana.sadhana.dto.SadhanaAnalyticsResponse.RankHistoryPoint;
import com.sadhana.sadhana.dto.SadhanaAnalyticsResponse.WeeklyPoint;
import com.sadhana.sadhana.dto.SadhanaAnalyticsResponse.WheelSlice;
import com.sadhana.sadhana.entity.SadhanaEntry;
import com.sadhana.sadhana.entity.SadhanaEntryActivity;
import com.sadhana.sadhana.repository.SadhanaEntryRepository;
import com.sadhana.user.entity.User;
import com.sadhana.user.repository.UserRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.DayOfWeek;
import java.time.LocalDate;
import java.time.YearMonth;
import java.time.format.TextStyle;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;

@Service
public class SadhanaAnalyticsServiceImpl implements SadhanaAnalyticsService {

    private static final double DAILY_BODY_MAX = SadhanaScoringSpec.BODY_WEEKLY_MAX / 7.0;
    private static final double DAILY_SOUL_MAX = SadhanaScoringSpec.SOUL_WEEKLY_MAX / 7.0;

    private final UserRepository userRepository;
    private final SadhanaEntryRepository entryRepository;
    private final SadhanaScoringSpec scoringSpec;

    public SadhanaAnalyticsServiceImpl(
            UserRepository userRepository,
            SadhanaEntryRepository entryRepository,
            SadhanaScoringSpec scoringSpec
    ) {
        this.userRepository = userRepository;
        this.entryRepository = entryRepository;
        this.scoringSpec = scoringSpec;
    }

    @Override
    @Transactional(readOnly = true)
    public SadhanaAnalyticsResponse getAnalytics(UUID devoteeId, AnalyticsPeriod period) {
        User devotee = userRepository.findWithDetailsById(devoteeId)
                .orElseThrow(() -> new ResourceNotFoundException("Devotee", devoteeId));

        String groupName = devotee.getGroup() != null ? devotee.getGroup().getName() : "Arjuna";
        String groupCode = devotee.getGroup() != null ? devotee.getGroup().getCode() : groupName.toUpperCase(Locale.ROOT);
        AnalyticsPeriod effectivePeriod = period != null ? period : AnalyticsPeriod.EIGHT_WEEKS;

        LocalDate todayIst = IstTimeUtil.todayIst();
        LocalDate currentWeekStart = todayIst.with(DayOfWeek.MONDAY);
        LocalDate rangeStart = currentWeekStart.minusWeeks(effectivePeriod.weekCount() - 1L);
        LocalDate prevRangeStart = rangeStart.minusWeeks(effectivePeriod.weekCount());

        // Fetch current + previous window in one query to compute improvement deltas
        List<SadhanaEntry> allEntries = entryRepository
                .findWithActivitiesByUserIdAndEntryDateBetweenOrderByEntryDateAsc(devoteeId, prevRangeStart, todayIst);

        List<SadhanaEntry> currentEntries = allEntries.stream()
                .filter(e -> !e.getEntryDate().isBefore(rangeStart))
                .toList();
        List<SadhanaEntry> previousEntries = allEntries.stream()
                .filter(e -> e.getEntryDate().isBefore(rangeStart))
                .toList();

        Map<LocalDate, SadhanaEntry> entryByDate = new HashMap<>();
        for (SadhanaEntry e : currentEntries) {
            entryByDate.put(e.getEntryDate(), e);
        }

        // Weekly points (includes current incomplete week marked locked=false)
        List<WeeklyPoint> weeklyPoints = buildWeeklyPoints(currentWeekStart, effectivePeriod.weekCount(), currentEntries, groupCode);
        List<WeeklyPoint> lockedWeeks = weeklyPoints.stream().filter(WeeklyPoint::locked).toList();

        // Monthly points (locked weeks only; missing weeks excluded)
        List<MonthlyPoint> monthlyPoints = buildMonthlyPoints(todayIst, allEntries, groupCode);

        // Daily calendar points (for Circular Ring Calendar + Heatmap)
        LocalDate calendarStart = todayIst.minusDays(94);
        Map<LocalDate, SadhanaEntry> calendarEntryMap = allEntries.stream()
                .filter(e -> !e.getEntryDate().isBefore(calendarStart))
                .collect(Collectors.toMap(SadhanaEntry::getEntryDate, e -> e, (a, b) -> b));
        List<DailyPoint> dailyPoints = buildDailyPoints(calendarStart, todayIst, currentWeekStart, calendarEntryMap, groupCode);

        // Pillar percentages over current period
        double bodyPct = avgOf(currentEntries.stream().map(e -> dailyPillarPct(e, "BODY", groupCode)).toList());
        double soulPct = avgOf(currentEntries.stream().map(e -> dailyPillarPct(e, "SOUL", groupCode)).toList());
        double studiesPct = avgOf(currentEntries.stream().map(e -> dailyPillarPct(e, "STUDIES", groupCode)).toList());
        double overallPct = round2((bodyPct + soulPct + studiesPct) / 3.0);

        double prevOverall = previousEntries.isEmpty() ? overallPct : round2(
                (avgOf(previousEntries.stream().map(e -> dailyPillarPct(e, "BODY", groupCode)).toList())
                        + avgOf(previousEntries.stream().map(e -> dailyPillarPct(e, "SOUL", groupCode)).toList())
                        + avgOf(previousEntries.stream().map(e -> dailyPillarPct(e, "STUDIES", groupCode)).toList())) / 3.0);
        double improvementDelta = round2(overallPct - prevOverall);

        // Consistency & streaks (late entries count toward both!)
        int onTimeCount = (int) dailyPoints.stream().filter(d -> "ON_TIME".equals(d.submissionState())).count();
        int lateCount = (int) dailyPoints.stream().filter(d -> "LATE".equals(d.submissionState())).count();
        int missedCount = (int) dailyPoints.stream().filter(d -> "MISSED".equals(d.submissionState())).count();
        int eligibleDays = onTimeCount + lateCount + missedCount;
        double consistencyPct = eligibleDays == 0 ? 0.0 : round2(((onTimeCount + lateCount) * 100.0) / eligibleDays);

        int[] streaks = computeStreaks(entryRepository.findByUserIdOrderByEntryDateAsc(devoteeId), todayIst);
        String mostConsistentWeekday = computeMostConsistentWeekday(currentEntries);

        double weeklyAvg = lockedWeeks.isEmpty()
                ? overallPct
                : round2(avgOf(lockedWeeks.stream().map(WeeklyPoint::finalPercent).toList()));
        double monthlyAvg = monthlyPoints.isEmpty()
                ? weeklyAvg
                : round2(avgOf(monthlyPoints.stream().map(MonthlyPoint::overallPercent).toList()));

        String bestCatLabel = "Soul";
        double bestCatPct = soulPct;
        if (bodyPct > bestCatPct) {
            bestCatLabel = "Body";
            bestCatPct = bodyPct;
        }
        if (studiesPct > bestCatPct) {
            bestCatLabel = "Studies";
            bestCatPct = studiesPct;
        }

        KpiData kpis = new KpiData(
                overallPct,
                consistencyPct,
                streaks[0],
                streaks[1],
                weeklyAvg,
                monthlyAvg,
                bestCatLabel,
                round2(bestCatPct),
                improvementDelta,
                lockedWeeks.size(),
                onTimeCount,
                lateCount,
                missedCount
        );

        // Activity rows & 9 wheel slices (dynamic per group — Yudhishtir omits STUDY_HOURS)
        List<ActivityRow> activityRows = buildActivityRows(currentEntries, previousEntries, groupCode, effectivePeriod.weekCount());
        List<WheelSlice> wheelSlices = buildWheelSlices(activityRows, currentEntries, groupCode, eligibleDays == 0 ? 1 : currentEntries.size());

        // Privacy-safe own leaderboard rank history (locked weeks only)
        List<RankHistoryPoint> rankHistory = buildRankHistory(
                devotee.getCentre().getId(), devoteeId, groupCode, lockedWeeks);

        // Rule-based insights
        List<Insight> insights = buildInsights(bestCatLabel, bestCatPct, activityRows, groupCode);

        return new SadhanaAnalyticsResponse(
                effectivePeriod.name(),
                devotee.getId(),
                devotee.getFullName(),
                devotee.getUniqueId(),
                groupName,
                SadhanaScoringSpec.CONFIG_VERSION,
                mostConsistentWeekday,
                round2(bodyPct),
                round2(soulPct),
                round2(studiesPct),
                kpis,
                wheelSlices,
                weeklyPoints,
                monthlyPoints,
                dailyPoints,
                activityRows,
                rankHistory,
                insights
        );
    }

    private List<WeeklyPoint> buildWeeklyPoints(
            LocalDate currentWeekStart, int count, List<SadhanaEntry> entries, String groupCode) {
        Map<LocalDate, List<SadhanaEntry>> byWeek = entries.stream()
                .collect(Collectors.groupingBy(SadhanaEntry::getWeekStartDate));
        List<WeeklyPoint> points = new ArrayList<>();
        for (int i = count - 1; i >= 0; i--) {
            LocalDate weekStart = currentWeekStart.minusWeeks(i);
            List<SadhanaEntry> weekEntries = byWeek.getOrDefault(weekStart, List.of());
            boolean locked = i != 0 && (weekEntries.isEmpty()
                    ? weekStart.isBefore(currentWeekStart)
                    : weekEntries.stream().allMatch(SadhanaEntry::isLocked));
            double body = round2(avgOf(weekEntries.stream().map(e -> dailyPillarPct(e, "BODY", groupCode)).toList()));
            double soul = round2(avgOf(weekEntries.stream().map(e -> dailyPillarPct(e, "SOUL", groupCode)).toList()));
            double studies = round2(avgOf(weekEntries.stream().map(e -> dailyPillarPct(e, "STUDIES", groupCode)).toList()));
            double finalPct = round2((body + soul + studies) / 3.0);
            points.add(new WeeklyPoint(
                    weekStart,
                    "W" + (count - i),
                    locked,
                    finalPct,
                    body,
                    soul,
                    studies
            ));
        }
        return points;
    }

    private List<MonthlyPoint> buildMonthlyPoints(
            LocalDate todayIst, List<SadhanaEntry> entries, String groupCode) {
        // Group strictly locked entries by week, then average eligible locked weeks per calendar month
        Map<LocalDate, List<SadhanaEntry>> lockedByWeek = entries.stream()
                .filter(SadhanaEntry::isLocked)
                .collect(Collectors.groupingBy(SadhanaEntry::getWeekStartDate));

        List<MonthlyPoint> result = new ArrayList<>();
        YearMonth currentYm = YearMonth.from(todayIst);
        for (int i = 5; i >= 0; i--) {
            YearMonth ym = currentYm.minusMonths(i);
            List<Double> weekOveralls = new ArrayList<>();
            List<Double> weekBodies = new ArrayList<>();
            List<Double> weekSouls = new ArrayList<>();
            List<Double> weekStudies = new ArrayList<>();
            int filledDays = 0;

            for (Map.Entry<LocalDate, List<SadhanaEntry>> wk : lockedByWeek.entrySet()) {
                if (!YearMonth.from(wk.getKey()).equals(ym)) continue;
                List<SadhanaEntry> wkEntries = wk.getValue();
                if (wkEntries.isEmpty()) continue;
                double b = avgOf(wkEntries.stream().map(e -> dailyPillarPct(e, "BODY", groupCode)).toList());
                double s = avgOf(wkEntries.stream().map(e -> dailyPillarPct(e, "SOUL", groupCode)).toList());
                double st = avgOf(wkEntries.stream().map(e -> dailyPillarPct(e, "STUDIES", groupCode)).toList());
                weekBodies.add(b);
                weekSouls.add(s);
                weekStudies.add(st);
                weekOveralls.add((b + s + st) / 3.0);
                filledDays += wkEntries.size();
            }

            if (weekOveralls.isEmpty()) {
                continue; // Exclude months with 0 eligible locked weeks rather than artificial 0
            }

            int eligibleDays = weekOveralls.size() * 7;
            result.add(new MonthlyPoint(
                    ym.getMonth().getDisplayName(TextStyle.SHORT, Locale.ENGLISH),
                    round2(avgOf(weekOveralls)),
                    round2(avgOf(weekBodies)),
                    round2(avgOf(weekSouls)),
                    round2(avgOf(weekStudies)),
                    round2((filledDays * 100.0) / Math.max(1, eligibleDays)),
                    weekOveralls.size()
            ));
        }
        return result;
    }

    private List<DailyPoint> buildDailyPoints(
            LocalDate start,
            LocalDate todayIst,
            LocalDate currentWeekStart,
            Map<LocalDate, SadhanaEntry> entryByDate,
            String groupCode
    ) {
        List<DailyPoint> points = new ArrayList<>();
        for (LocalDate d = start; !d.isAfter(todayIst); d = d.plusDays(1)) {
            SadhanaEntry entry = entryByDate.get(d);
            boolean isToday = d.equals(todayIst);
            boolean weekLocked = d.isBefore(currentWeekStart);

            if (entry == null) {
                points.add(new DailyPoint(
                        d,
                        0.0,
                        isToday ? "PENDING" : "MISSED",
                        weekLocked,
                        0.0,
                        0.0,
                        0.0,
                        0.0,
                        isToday ? "Not filled yet" : null,
                        isToday ? "Fill your Sadhana card today to keep your streak alive."
                                : "No entry recorded for this day.",
                        List.of()
                ));
                continue;
            }

            boolean onTime = entry.getCardFillingMarks() > 0;
            String submissionState = onTime ? "ON_TIME" : "LATE";
            double b = round2(dailyPillarPct(entry, "BODY", groupCode));
            double s = round2(dailyPillarPct(entry, "SOUL", groupCode));
            double st = round2(dailyPillarPct(entry, "STUDIES", groupCode));
            double overall = round2((b + s + st) / 3.0);

            List<DayActivityInsight> actInsights = entry.getActivities().stream()
                    .filter(a -> scoringSpec.isApplicableToGroup(a.getActivityCode(), groupCode))
                    .map(a -> new DayActivityInsight(
                            a.getActivityCode(),
                            a.getActivityName(),
                            pillarForCode(a.getActivityCode()),
                            a.getRawValue(),
                            a.getCalculatedMarks(),
                            round2(scoringSpec.weeklyMaxMarks(a.getActivityCode()) / 7.0),
                            a.getCalculatedMarks() < 0 ? "Penalty applied" : null
                    ))
                    .toList();

            points.add(new DailyPoint(
                    d,
                    overall,
                    submissionState,
                    entry.isLocked(),
                    b,
                    s,
                    st,
                    entry.getCardFillingMarks(),
                    onTime ? "Submitted on time" : "Late submission (0 card marks)",
                    null,
                    actInsights
            ));
        }
        return points;
    }

    private List<ActivityRow> buildActivityRows(
            List<SadhanaEntry> currentEntries,
            List<SadhanaEntry> previousEntries,
            String groupCode,
            int weekCount
    ) {
        Map<String, List<SadhanaEntryActivity>> byCode = new LinkedHashMap<>();
        for (SadhanaEntry e : currentEntries) {
            for (SadhanaEntryActivity a : e.getActivities()) {
                if (scoringSpec.isApplicableToGroup(a.getActivityCode(), groupCode)) {
                    byCode.computeIfAbsent(a.getActivityCode(), k -> new ArrayList<>()).add(a);
                }
            }
        }
        Map<String, List<SadhanaEntryActivity>> prevByCode = new HashMap<>();
        for (SadhanaEntry e : previousEntries) {
            for (SadhanaEntryActivity a : e.getActivities()) {
                if (scoringSpec.isApplicableToGroup(a.getActivityCode(), groupCode)) {
                    prevByCode.computeIfAbsent(a.getActivityCode(), k -> new ArrayList<>()).add(a);
                }
            }
        }

        int eligibleDays = Math.max(1, currentEntries.size());
        List<ActivityRow> rows = new ArrayList<>();
        for (Map.Entry<String, List<SadhanaEntryActivity>> item : byCode.entrySet()) {
            String code = item.getKey();
            List<SadhanaEntryActivity> acts = item.getValue();
            double dailyMax = Math.max(1.0, scoringSpec.weeklyMaxMarks(code) / 7.0);
            double obtained = acts.stream().mapToDouble(SadhanaEntryActivity::getCalculatedMarks).sum();
            double achievement = clampPct((obtained / (dailyMax * Math.max(1, acts.size()))) * 100.0);

            List<SadhanaEntryActivity> prevActs = prevByCode.getOrDefault(code, List.of());
            double prevAchievement = prevActs.isEmpty() ? achievement : clampPct(
                    (prevActs.stream().mapToDouble(SadhanaEntryActivity::getCalculatedMarks).sum()
                            / (dailyMax * prevActs.size())) * 100.0);

            Double weeklyTarget = scoringSpec.weeklyTarget(code, groupCode);
            Double targetProgress = null;
            String targetLabel = "Daily target";
            String actualLabel = acts.size() + " days";
            if (weeklyTarget != null && weeklyTarget > 0) {
                double sumRaw = acts.stream().mapToDouble(a -> parseNumeric(a.getRawValue())).sum();
                double weeklyAvgRaw = sumRaw / Math.max(1, weekCount);
                targetProgress = round2(Math.min(1.0, weeklyAvgRaw / weeklyTarget));
                actualLabel = round2(weeklyAvgRaw) + "/wk";
                targetLabel = round2(weeklyTarget) + "/wk";
            }

            List<DistributionBucket> buckets = buildDistribution(code, acts);
            rows.add(new ActivityRow(
                    code,
                    acts.get(0).getActivityName(),
                    sliceForCode(code),
                    pillarForCode(code),
                    round2(achievement),
                    round2((acts.size() * 100.0) / eligibleDays),
                    round2(achievement - prevAchievement),
                    actualLabel,
                    targetLabel,
                    targetProgress,
                    buckets.isEmpty() ? null : "Submitted values distribution",
                    buckets
            ));
        }

        // Always include Card Filling row for the 9th slice
        long onTime = currentEntries.stream().filter(e -> e.getCardFillingMarks() > 0).count();
        long late = currentEntries.size() - onTime;
        double cardPct = currentEntries.isEmpty() ? 0.0 : round2((onTime * 100.0) / currentEntries.size());
        rows.add(new ActivityRow(
                "FILLING_CARD",
                "Filling Sadhana Card",
                "card_filling",
                "META",
                cardPct,
                100.0,
                0.0,
                onTime + " on-time",
                "5 marks/day",
                currentEntries.isEmpty() ? 0.0 : round2(onTime / (double) currentEntries.size()),
                "Card submission timeliness",
                List.of(
                        new DistributionBucket("On Time", (int) onTime, true),
                        new DistributionBucket("Late (0m)", (int) late, false)
                )
        ));
        return rows;
    }

    private List<WheelSlice> buildWheelSlices(
            List<ActivityRow> rows, List<SadhanaEntry> entries, String groupCode, int totalDays) {
        boolean isYudhishtir = "YUDHISHTIR".equalsIgnoreCase(groupCode);
        Map<String, List<ActivityRow>> bySlice = rows.stream()
                .collect(Collectors.groupingBy(ActivityRow::sliceId));

        List<SliceSpec> specs = List.of(
                new SliceSpec("wake_up", "Wake Up", "Wake", "BODY"),
                new SliceSpec("sleep_rest", "Sleep & Rest", "Sleep", "BODY"),
                new SliceSpec("japa", "Japa", "Japa", "SOUL"),
                new SliceSpec("reading", "SP Book Reading", "Reading", "SOUL"),
                new SliceSpec("hearing", "Hearing", "Hearing", "SOUL"),
                new SliceSpec("morning_program", "Morning Program", "Morning", "SOUL"),
                new SliceSpec("study_skills", isYudhishtir ? "Skill Learning" : "Study & Skills",
                        isYudhishtir ? "Skills" : "Study", "STUDIES"),
                new SliceSpec("cleanliness", "Cleanliness", "Clean", "STUDIES"),
                new SliceSpec("card_filling", "Card Filling", "Card", "META")
        );

        List<WheelSlice> slices = new ArrayList<>();
        for (SliceSpec spec : specs) {
            List<ActivityRow> sRows = bySlice.getOrDefault(spec.id(), List.of());
            double score = sRows.isEmpty() ? 0.0 : round2(avgOf(sRows.stream().map(ActivityRow::achievementPercent).toList()));
            double delta = sRows.isEmpty() ? 0.0 : round2(avgOf(sRows.stream().map(ActivityRow::deltaPercent).toList()));
            String metric = sRows.isEmpty() ? "No data" : sRows.get(0).actualLabel();
            List<String> codes = sRows.stream().map(ActivityRow::code).toList();
            slices.add(new WheelSlice(
                    spec.id(),
                    spec.title(),
                    spec.shortLabel(),
                    spec.pillar(),
                    score,
                    delta,
                    metric,
                    codes,
                    entries.size(),
                    Math.max(entries.size(), totalDays)
            ));
        }
        return slices;
    }

    private List<RankHistoryPoint> buildRankHistory(
            UUID centreId, UUID devoteeId, String groupCode, List<WeeklyPoint> lockedWeeks) {
        List<RankHistoryPoint> history = new ArrayList<>();
        List<WeeklyPoint> recent = lockedWeeks.size() > 6
                ? lockedWeeks.subList(lockedWeeks.size() - 6, lockedWeeks.size())
                : lockedWeeks;

        for (WeeklyPoint w : recent) {
            List<SadhanaEntry> weekEntries = entryRepository
                    .findByCentreIdAndLockedTrueAndWeekStartDate(centreId, w.weekStartDate());
            Map<UUID, Double> scoreByUser = new HashMap<>();
            for (SadhanaEntry e : weekEntries) {
                if (groupCode.equalsIgnoreCase(e.getGroupCode())) {
                    scoreByUser.merge(e.getUserId(), e.getCalculatedScore(), Double::sum);
                }
            }
            if (!scoreByUser.containsKey(devoteeId)) continue;
            List<Double> sortedDesc = scoreByUser.values().stream()
                    .sorted(Comparator.reverseOrder())
                    .toList();
            double myScore = scoreByUser.get(devoteeId);
            int rank = 1;
            for (double s : sortedDesc) {
                if (s > myScore) rank++;
            }
            history.add(new RankHistoryPoint(w.label(), rank, scoreByUser.size()));
        }
        return history;
    }

    private List<Insight> buildInsights(
            String bestCategory, double bestPct, List<ActivityRow> rows, String groupCode) {
        List<Insight> list = new ArrayList<>();
        list.add(new Insight(
                "ACHIEVEMENT",
                "Strongest Pillar: " + bestCategory,
                bestCategory + " is leading your Sadhana at " + round2(bestPct) + "% for the selected period.",
                "Soul".equalsIgnoreCase(bestCategory) ? "japa" : ("Body".equalsIgnoreCase(bestCategory) ? "wake_up" : "study_skills")
        ));

        rows.stream()
                .filter(r -> !"FILLING_CARD".equals(r.code()))
                .min(Comparator.comparingDouble(ActivityRow::achievementPercent))
                .ifPresent(weakest -> list.add(new Insight(
                        "RECOMMENDATION",
                        "Focus on " + weakest.name(),
                        weakest.name() + " is currently at " + weakest.achievementPercent() + "% — improving this gives the fastest overall lift.",
                        weakest.sliceId()
                )));

        if ("YUDHISHTIR".equalsIgnoreCase(groupCode)) {
            list.add(new Insight(
                    "OBSERVATION",
                    "Yudhishtir Group Targets",
                    "Study Hours are automatically excluded for Yudhishtir; Studies & Cleanliness is scored out of 115 max marks.",
                    "study_skills"
            ));
        }
        return list;
    }

    private List<DistributionBucket> buildDistribution(String code, List<SadhanaEntryActivity> acts) {
        Map<String, Integer> counts = new LinkedHashMap<>();
        for (SadhanaEntryActivity a : acts) {
            counts.merge(a.getRawValue(), 1, Integer::sum);
        }
        if (counts.size() > 6) {
            return List.of();
        }
        return counts.entrySet().stream()
                .map(e -> new DistributionBucket(e.getKey(), e.getValue(),
                        "ON_TIME".equalsIgnoreCase(e.getKey()) || "true".equalsIgnoreCase(e.getKey())))
                .toList();
    }

    private double dailyPillarPct(SadhanaEntry entry, String pillar, String groupCode) {
        double sum = 0.0;
        for (SadhanaEntryActivity a : entry.getActivities()) {
            if (!scoringSpec.isApplicableToGroup(a.getActivityCode(), groupCode)) continue;
            if (pillar.equals(pillarForCode(a.getActivityCode()))) {
                sum += a.getCalculatedMarks();
            }
        }
        double max = switch (pillar) {
            case "BODY" -> DAILY_BODY_MAX;
            case "SOUL" -> DAILY_SOUL_MAX;
            default -> scoringSpec.studiesAndCleanlinessMax(groupCode) / 7.0;
        };
        return max <= 0 ? 0.0 : clampPct((sum / max) * 100.0);
    }

    private String pillarForCode(String code) {
        return switch (code) {
            case "WAKE_UP_TIME", "DAY_REST_MINUTES", "TO_BED_TIME" -> "BODY";
            case "JAPA_COMPLETION_TIME", "SP_BOOK_READING_MINUTES", "PRESCRIBED_HEARING_MINUTES",
                    "COMMON_COUNSELLOR_CLASS", "MANGAL_ARTI_NA_TA", "MORNING_CLASS",
                    "SHIKSHASHTAKAM_REPORTING" -> "SOUL";
            default -> "STUDIES";
        };
    }

    private String sliceForCode(String code) {
        return switch (code) {
            case "WAKE_UP_TIME" -> "wake_up";
            case "TO_BED_TIME", "DAY_REST_MINUTES" -> "sleep_rest";
            case "JAPA_COMPLETION_TIME" -> "japa";
            case "SP_BOOK_READING_MINUTES" -> "reading";
            case "PRESCRIBED_HEARING_MINUTES", "COMMON_COUNSELLOR_CLASS" -> "hearing";
            case "MANGAL_ARTI_NA_TA", "MORNING_CLASS", "SHIKSHASHTAKAM_REPORTING" -> "morning_program";
            case "STUDY_HOURS", "SKILL_LEARNING" -> "study_skills";
            case "CLEANLINESS", "CLEANING_ALLOTTED_AREA" -> "cleanliness";
            default -> "card_filling";
        };
    }

    private int[] computeStreaks(List<SadhanaEntry> allEntries, LocalDate todayIst) {
        if (allEntries.isEmpty()) return new int[]{0, 0};
        List<LocalDate> dates = allEntries.stream()
                .map(SadhanaEntry::getEntryDate)
                .distinct()
                .sorted()
                .toList();

        int best = 1;
        int run = 1;
        for (int i = 1; i < dates.size(); i++) {
            if (dates.get(i).equals(dates.get(i - 1).plusDays(1))) {
                run++;
                if (run > best) best = run;
            } else {
                run = 1;
            }
        }

        int current = 0;
        LocalDate cursor = dates.contains(todayIst) ? todayIst : todayIst.minusDays(1);
        for (int i = dates.size() - 1; i >= 0; i--) {
            if (dates.get(i).equals(cursor)) {
                current++;
                cursor = cursor.minusDays(1);
            } else if (dates.get(i).isBefore(cursor)) {
                break;
            }
        }
        return new int[]{current, best};
    }

    private String computeMostConsistentWeekday(List<SadhanaEntry> entries) {
        if (entries.isEmpty()) return "Monday";
        return entries.stream()
                .collect(Collectors.groupingBy(e -> e.getEntryDate().getDayOfWeek(), Collectors.counting()))
                .entrySet().stream()
                .max(Map.Entry.comparingByValue())
                .map(e -> e.getKey().getDisplayName(TextStyle.FULL, Locale.ENGLISH))
                .orElse("Monday");
    }

    private double parseNumeric(String raw) {
        try {
            return Double.parseDouble(raw);
        } catch (Exception ignored) {
            return 0.0;
        }
    }

    private double avgOf(List<Double> values) {
        if (values == null || values.isEmpty()) return 0.0;
        return values.stream().mapToDouble(Double::doubleValue).average().orElse(0.0);
    }

    private double clampPct(double val) {
        return Math.max(0.0, Math.min(100.0, val));
    }

    private double round2(double value) {
        return BigDecimal.valueOf(value).setScale(2, RoundingMode.HALF_UP).doubleValue();
    }

    private record SliceSpec(String id, String title, String shortLabel, String pillar) {}
}
