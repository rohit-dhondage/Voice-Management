package com.sadhana.sadhana.service;

import com.sadhana.sadhana.dto.CategoryScoreSummaryResponse;
import com.sadhana.sadhana.dto.SadhanaSlabResponse;
import com.sadhana.sadhana.dto.WeeklyTargetProgressResponse;
import com.sadhana.sadhana.entity.SadhanaActivity;
import com.sadhana.sadhana.entity.SadhanaCategory;
import com.sadhana.sadhana.entity.SadhanaEntry;
import com.sadhana.sadhana.entity.SadhanaEntryActivity;
import org.springframework.stereotype.Component;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

/**
 * Single source of truth for the v0.4.0 (22 Dec 2026) Sadhana Scoring Specification:
 * category max marks, per-group targets/slabs, explicit notDoneValues, and final percentage formula.
 */
@Component
public class SadhanaScoringSpec {

    public static final String CONFIG_VERSION = "2026.12.22-v1";

    public static final double BODY_WEEKLY_MAX = 525.0;
    public static final double SOUL_WEEKLY_MAX = 440.0;

    public boolean isApplicableToGroup(String activityCode, String groupCode) {
        if ("COLLEGE_CLASS_BUNKS".equals(activityCode) || "COLLEGE_CLASS_SLEEPS".equals(activityCode)) {
            return false;
        }
        if ("STUDY_HOURS".equals(activityCode) && "YUDHISHTIR".equalsIgnoreCase(groupCode)) {
            return false;
        }
        return true;
    }

    public double studiesAndCleanlinessMax(String groupCode) {
        return "YUDHISHTIR".equalsIgnoreCase(groupCode) ? 115.0 : 170.0;
    }

    public double weeklyMaxMarks(String activityCode) {
        return switch (activityCode) {
            case "WAKE_UP_TIME", "DAY_REST_MINUTES", "TO_BED_TIME", "JAPA_COMPLETION_TIME" -> 175.0;
            case "SP_BOOK_READING_MINUTES" -> 120.0;
            case "PRESCRIBED_HEARING_MINUTES" -> 30.0;
            case "COMMON_COUNSELLOR_CLASS", "SKILL_LEARNING" -> 10.0;
            case "MANGAL_ARTI_NA_TA", "MORNING_CLASS", "SHIKSHASHTAKAM_REPORTING",
                    "CLEANLINESS", "CLEANING_ALLOTTED_AREA" -> 35.0;
            case "STUDY_HOURS" -> 55.0;
            default -> 0.0;
        };
    }

    public Double weeklyTarget(String activityCode, String groupCode) {
        String group = groupCode != null ? groupCode.toUpperCase() : "ARJUNA";
        return switch (activityCode) {
            case "SP_BOOK_READING_MINUTES" -> switch (group) {
                case "NAKULA" -> 210.0;
                case "ARJUNA" -> 270.0;
                case "BHIMA" -> 300.0;
                case "YUDHISHTIR" -> 330.0;
                default -> 270.0;
            };
            case "PRESCRIBED_HEARING_MINUTES" -> switch (group) {
                case "NAKULA" -> 90.0;
                case "ARJUNA" -> 180.0;
                case "BHIMA" -> 210.0;
                case "YUDHISHTIR" -> 240.0;
                default -> 180.0;
            };
            case "STUDY_HOURS" -> "YUDHISHTIR".equals(group) ? null : switch (group) {
                case "NAKULA" -> 13.0;
                default -> 30.0;
            };
            case "SKILL_LEARNING" -> 600.0;
            default -> null;
        };
    }

    public Object notDoneValue(SadhanaActivity act) {
        return switch (act.getValueType()) {
            case BOOLEAN -> false;
            case INTEGER -> "DAY_REST_MINUTES".equals(act.getCode()) ? 0 : 0;
            case DECIMAL -> 0.0;
            case TIME -> "23:59";
            case ENUM -> "ABSENT";
        };
    }

    public List<SadhanaSlabResponse> slabs(String activityCode, String groupCode) {
        String group = groupCode != null ? groupCode.toUpperCase() : "ARJUNA";
        return switch (activityCode) {
            case "WAKE_UP_TIME" -> "NAKULA".equals(group)
                    ? List.of(
                            new SadhanaSlabResponse("<= 05:00", "05:00", 25),
                            new SadhanaSlabResponse("<= 05:15", "05:15", 20),
                            new SadhanaSlabResponse("<= 05:25", "05:25", 15),
                            new SadhanaSlabResponse("<= 05:30", "05:30", 0),
                            new SadhanaSlabResponse("> 05:30", "23:59", -5))
                    : List.of(
                            new SadhanaSlabResponse("<= 03:55", "03:55", 25),
                            new SadhanaSlabResponse("<= 04:00", "04:00", 20),
                            new SadhanaSlabResponse("<= 04:05", "04:05", 15),
                            new SadhanaSlabResponse("<= 04:10", "04:10", 10),
                            new SadhanaSlabResponse("<= 04:15", "04:15", 5),
                            new SadhanaSlabResponse("<= 04:20", "04:20", 0),
                            new SadhanaSlabResponse("> 04:20", "23:59", -5));
            case "DAY_REST_MINUTES" -> List.of(
                    new SadhanaSlabResponse("< 30 mins", "29", 25),
                    new SadhanaSlabResponse("<= 60 mins", "60", 20),
                    new SadhanaSlabResponse("<= 70 mins", "70", 15),
                    new SadhanaSlabResponse("<= 80 mins", "80", 10),
                    new SadhanaSlabResponse("<= 90 mins", "90", 5),
                    new SadhanaSlabResponse("<= 100 mins", "100", 0),
                    new SadhanaSlabResponse("> 100 mins", "600", -5));
            case "TO_BED_TIME" -> ("ARJUNA".equals(group) || "BHIMA".equals(group))
                    ? List.of(
                            new SadhanaSlabResponse("<= 21:30", "21:30", 25),
                            new SadhanaSlabResponse("<= 21:45", "21:45", 20),
                            new SadhanaSlabResponse("<= 22:00", "22:00", 15),
                            new SadhanaSlabResponse("<= 22:15", "22:15", 5),
                            new SadhanaSlabResponse("<= 22:20", "22:20", 0),
                            new SadhanaSlabResponse("> 22:20", "23:59", -5))
                    : List.of(
                            new SadhanaSlabResponse("<= 21:45", "21:45", 25),
                            new SadhanaSlabResponse("<= 22:00", "22:00", 20),
                            new SadhanaSlabResponse("<= 22:10", "22:10", 15),
                            new SadhanaSlabResponse("<= 22:15", "22:15", 10),
                            new SadhanaSlabResponse("<= 22:20", "22:20", 5),
                            new SadhanaSlabResponse("<= 22:30", "22:30", 0),
                            new SadhanaSlabResponse("> 22:30", "23:59", -5));
            case "JAPA_COMPLETION_TIME" -> List.of(
                    new SadhanaSlabResponse("<= 06:30", "06:30", 25),
                    new SadhanaSlabResponse("<= 10:00", "10:00", 20),
                    new SadhanaSlabResponse("<= 13:00", "13:00", 15),
                    new SadhanaSlabResponse("<= 15:00", "15:00", 10),
                    new SadhanaSlabResponse("<= 18:00", "18:00", 5),
                    new SadhanaSlabResponse("<= 21:00", "21:00", 0),
                    new SadhanaSlabResponse("> 21:00", "23:59", -5));
            default -> null;
        };
    }

    private static final java.util.Set<String> WEEKLY_TOTAL_CODES = java.util.Set.of(
            "SP_BOOK_READING_MINUTES",
            "PRESCRIBED_HEARING_MINUTES",
            "STUDY_HOURS",
            "SKILL_LEARNING"
    );

    public List<CategoryScoreSummaryResponse> buildCategorySummaries(
            String groupCode, List<SadhanaEntry> entries, Map<String, SadhanaCategory> categoryByCode) {
        double bodyEarned = 0.0;
        double soulEarned = 0.0;
        double studiesEarned = 0.0;

        Map<String, Double> weeklyTotalsByCode = new java.util.HashMap<>();
        boolean commonClassDone = false;

        for (SadhanaEntry entry : entries) {
            studiesEarned += entry.getCardFillingMarks();
            for (SadhanaEntryActivity act : entry.getActivities()) {
                String code = act.getActivityCode();
                if (WEEKLY_TOTAL_CODES.contains(code)) {
                    weeklyTotalsByCode.merge(code, Double.parseDouble(act.getRawValue()), Double::sum);
                    continue;
                }
                if ("COMMON_COUNSELLOR_CLASS".equals(code)) {
                    if (Boolean.parseBoolean(act.getRawValue())) {
                        commonClassDone = true;
                    }
                    continue;
                }
                SadhanaCategory cat = categoryByCode.get(code);
                if (cat == null) continue;
                switch (cat) {
                    case BODY -> bodyEarned += act.getCalculatedMarks();
                    case SOUL -> soulEarned += act.getCalculatedMarks();
                    case STUDIES_AND_CLEANLINESS -> studiesEarned += act.getCalculatedMarks();
                }
            }
        }

        if (commonClassDone) {
            soulEarned += weeklyMaxMarks("COMMON_COUNSELLOR_CLASS");
        }
        for (Map.Entry<String, Double> e : weeklyTotalsByCode.entrySet()) {
            String code = e.getKey();
            if (!isApplicableToGroup(code, groupCode)) continue;
            Double target = weeklyTarget(code, groupCode);
            if (target == null || target <= 0) continue;
            double marks = Math.min(e.getValue() / target, 1.0) * weeklyMaxMarks(code);
            SadhanaCategory cat = categoryByCode.get(code);
            if (cat == SadhanaCategory.SOUL) {
                soulEarned += marks;
            } else if (cat == SadhanaCategory.STUDIES_AND_CLEANLINESS) {
                studiesEarned += marks;
            }
        }

        double studiesMax = studiesAndCleanlinessMax(groupCode);
        return List.of(
                new CategoryScoreSummaryResponse(
                        SadhanaCategory.BODY.name(),
                        round2(bodyEarned),
                        BODY_WEEKLY_MAX,
                        round2(Math.max(0.0, (bodyEarned / BODY_WEEKLY_MAX) * 100.0))),
                new CategoryScoreSummaryResponse(
                        SadhanaCategory.SOUL.name(),
                        round2(soulEarned),
                        SOUL_WEEKLY_MAX,
                        round2(Math.max(0.0, (soulEarned / SOUL_WEEKLY_MAX) * 100.0))),
                new CategoryScoreSummaryResponse(
                        SadhanaCategory.STUDIES_AND_CLEANLINESS.name(),
                        round2(studiesEarned),
                        studiesMax,
                        round2(Math.max(0.0, (studiesEarned / studiesMax) * 100.0)))
        );
    }

    public double computeFinalWeeklyPercentage(List<CategoryScoreSummaryResponse> summaries) {
        if (summaries.isEmpty()) {
            return 0.0;
        }
        double avg = summaries.stream()
                .mapToDouble(CategoryScoreSummaryResponse::percentage)
                .average()
                .orElse(0.0);
        return round2(avg);
    }

    public List<WeeklyTargetProgressResponse> buildWeeklyTargetProgress(
            String groupCode, List<SadhanaEntry> entries, List<SadhanaActivity> activeActivities) {
        Map<String, List<SadhanaEntryActivity>> byCode = entries.stream()
                .flatMap(e -> e.getActivities().stream())
                .collect(Collectors.groupingBy(SadhanaEntryActivity::getActivityCode));

        List<WeeklyTargetProgressResponse> progress = new ArrayList<>();
        for (SadhanaActivity act : activeActivities) {
            Double target = weeklyTarget(act.getCode(), groupCode);
            if (target == null) continue;

            List<SadhanaEntryActivity> items = byCode.getOrDefault(act.getCode(), List.of());
            double actual = items.stream()
                    .mapToDouble(i -> Double.parseDouble(i.getRawValue()))
                    .sum();
            double maxMarks = weeklyMaxMarks(act.getCode());
            double earned = target > 0 ? Math.min(actual / target, 1.0) * maxMarks : 0.0;
            progress.add(new WeeklyTargetProgressResponse(
                    act.getCode(),
                    act.getName(),
                    round2(actual),
                    target,
                    round2(earned),
                    maxMarks
            ));
        }
        return progress;
    }

    private double round2(double val) {
        return Math.round(val * 100.0) / 100.0;
    }
}
