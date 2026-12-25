package com.sadhana.sadhana.service;

import com.sadhana.common.exception.BadRequestException;
import com.sadhana.sadhana.entity.SadhanaActivity;
import org.springframework.stereotype.Component;

import java.time.LocalTime;
import java.time.format.DateTimeFormatter;
import java.time.format.DateTimeParseException;
import java.util.Arrays;
import java.util.List;

/**
 * Workbook-aligned Sadhana scoring engine supporting Nakula, Arjuna, Bhima, and Yudhishtir.
 */
@Component
public class WorkbookSadhanaScoringEngine implements SadhanaScoringEngine {

    private static final DateTimeFormatter HH_MM = DateTimeFormatter.ofPattern("HH:mm");

    @Override
    public String validateAndNormalize(SadhanaActivity activity, Object rawValue) {
        if (rawValue == null) {
            throw new BadRequestException("INVALID_ACTIVITY_VALUE",
                    "Value is required for activity: " + activity.getName());
        }

        return switch (activity.getValueType()) {
            case BOOLEAN -> parseBoolean(activity, rawValue);
            case INTEGER -> parseInteger(activity, rawValue);
            case DECIMAL -> parseDecimal(activity, rawValue);
            case TIME -> parseTime(activity, rawValue);
            case ENUM -> parseEnum(activity, rawValue);
        };
    }

    @Override
    public double calculateActivityMarks(String groupCode, SadhanaActivity activity, String normalizedValue) {
        String code = activity.getCode();
        return switch (code) {
            case "WAKE_UP_TIME" -> scoreWakeUp(groupCode, LocalTime.parse(normalizedValue, HH_MM));
            case "DAY_REST_MINUTES" -> scoreDayRest(Integer.parseInt(normalizedValue));
            case "TO_BED_TIME" -> scoreToBed(groupCode, LocalTime.parse(normalizedValue, HH_MM));
            case "JAPA_COMPLETION_TIME" -> scoreJapa(LocalTime.parse(normalizedValue, HH_MM));
            case "SP_BOOK_READING_MINUTES" -> scoreBookReading(groupCode, Integer.parseInt(normalizedValue));
            case "PRESCRIBED_HEARING_MINUTES" -> scoreHearing(groupCode, Integer.parseInt(normalizedValue));
            case "COMMON_COUNSELLOR_CLASS" -> Boolean.parseBoolean(normalizedValue) ? 10.0 : 0.0;
            case "MANGAL_ARTI_NA_TA", "MORNING_CLASS" -> scoreAttendance(normalizedValue);
            case "SHIKSHASHTAKAM_REPORTING" -> scoreShikshashtakam(normalizedValue);
            case "STUDY_HOURS" -> scoreStudyHours(groupCode, Double.parseDouble(normalizedValue));
            case "CLEANLINESS", "CLEANING_ALLOTTED_AREA" -> Boolean.parseBoolean(normalizedValue) ? 5.0 : 0.0;
            case "SKILL_LEARNING" -> scoreSkillLearning(Integer.parseInt(normalizedValue));
            default -> 0.0;
        };
    }

    private double scoreWakeUp(String groupCode, LocalTime time) {
        if ("NAKULA".equalsIgnoreCase(groupCode)) {
            if (!time.isAfter(LocalTime.of(5, 0))) return 25.0;
            if (!time.isAfter(LocalTime.of(5, 15))) return 20.0;
            if (!time.isAfter(LocalTime.of(5, 25))) return 15.0;
            if (!time.isAfter(LocalTime.of(5, 30))) return 0.0;
            return -5.0;
        }
        // Arjuna, Bhima, Yudhishtir
        if (!time.isAfter(LocalTime.of(3, 55))) return 25.0;
        if (!time.isAfter(LocalTime.of(4, 0))) return 20.0;
        if (!time.isAfter(LocalTime.of(4, 5))) return 15.0;
        if (!time.isAfter(LocalTime.of(4, 10))) return 10.0;
        if (!time.isAfter(LocalTime.of(4, 15))) return 5.0;
        if (!time.isAfter(LocalTime.of(4, 20))) return 0.0;
        return -5.0;
    }

    private double scoreDayRest(int minutes) {
        if (minutes < 30) return 25.0;
        if (minutes <= 60) return 20.0;
        if (minutes <= 70) return 15.0;
        if (minutes <= 80) return 10.0;
        if (minutes <= 90) return 5.0;
        if (minutes <= 100) return 0.0;
        return -5.0;
    }

    private double scoreToBed(String groupCode, LocalTime time) {
        // Early morning hours (00:00-03:59) count as late past 22:30
        if (time.isBefore(LocalTime.of(4, 0))) {
            return -5.0;
        }
        if ("ARJUNA".equalsIgnoreCase(groupCode) || "BHIMA".equalsIgnoreCase(groupCode)) {
            if (!time.isAfter(LocalTime.of(21, 30))) return 25.0;
            if (!time.isAfter(LocalTime.of(21, 45))) return 20.0;
            if (!time.isAfter(LocalTime.of(22, 0))) return 15.0;
            if (!time.isAfter(LocalTime.of(22, 15))) return 5.0;
            if (!time.isAfter(LocalTime.of(22, 20))) return 0.0;
            return -5.0;
        }
        // Nakula & Yudhishtir
        if (!time.isAfter(LocalTime.of(21, 45))) return 25.0;
        if (!time.isAfter(LocalTime.of(22, 0))) return 20.0;
        if (!time.isAfter(LocalTime.of(22, 10))) return 15.0;
        if (!time.isAfter(LocalTime.of(22, 15))) return 10.0;
        if (!time.isAfter(LocalTime.of(22, 20))) return 5.0;
        if (!time.isAfter(LocalTime.of(22, 30))) return 0.0;
        return -5.0;
    }

    private double scoreJapa(LocalTime time) {
        if (!time.isAfter(LocalTime.of(6, 30))) return 25.0;
        if (!time.isAfter(LocalTime.of(10, 0))) return 20.0;
        if (!time.isAfter(LocalTime.of(13, 0))) return 15.0;
        if (!time.isAfter(LocalTime.of(15, 0))) return 10.0;
        if (!time.isAfter(LocalTime.of(18, 0))) return 5.0;
        if (!time.isAfter(LocalTime.of(21, 0))) return 0.0;
        return -5.0;
    }

    private double scoreBookReading(String groupCode, int minutes) {
        double weeklyTargetMinutes = switch (groupCode.toUpperCase()) {
            case "NAKULA" -> 210.0;
            case "ARJUNA" -> 270.0;
            case "BHIMA" -> 300.0;
            case "YUDHISHTIR" -> 330.0;
            default -> 270.0;
        };
        double dailyTarget = weeklyTargetMinutes / 7.0;
        double dailyMaxMarks = 120.0 / 7.0;
        return Math.min(minutes / dailyTarget, 1.0) * dailyMaxMarks;
    }

    private double scoreHearing(String groupCode, int minutes) {
        double weeklyTargetMinutes = switch (groupCode.toUpperCase()) {
            case "NAKULA" -> 90.0;
            case "ARJUNA" -> 180.0;
            case "BHIMA" -> 210.0;
            case "YUDHISHTIR" -> 240.0;
            default -> 180.0;
        };
        double dailyTarget = weeklyTargetMinutes / 7.0;
        double dailyMaxMarks = 30.0 / 7.0;
        return Math.min(minutes / dailyTarget, 1.0) * dailyMaxMarks;
    }

    private double scoreAttendance(String status) {
        return switch (status) {
            case "ON_TIME" -> 5.0;
            case "LATE" -> 2.0;
            default -> 0.0;
        };
    }

    private double scoreShikshashtakam(String status) {
        return switch (status) {
            case "ON_TIME" -> 5.0;
            case "LATE" -> 0.0;
            default -> -5.0;
        };
    }

    private double scoreStudyHours(String groupCode, double hours) {
        double weeklyTarget = "NAKULA".equalsIgnoreCase(groupCode) ? 13.0 : 30.0;
        double dailyTarget = weeklyTarget / 7.0;
        double dailyMaxMarks = 55.0 / 7.0;
        return Math.min(hours / dailyTarget, 1.0) * dailyMaxMarks;
    }

    private double scoreSkillLearning(int minutes) {
        double dailyTarget = 600.0 / 7.0;
        double dailyMaxMarks = 10.0 / 7.0;
        return Math.min(minutes / dailyTarget, 1.0) * dailyMaxMarks;
    }

    private String parseBoolean(SadhanaActivity activity, Object raw) {
        if (raw instanceof Boolean b) {
            return b.toString();
        }
        String s = raw.toString().trim().toLowerCase();
        if ("true".equals(s) || "false".equals(s)) {
            return s;
        }
        throw new BadRequestException("INVALID_ACTIVITY_VALUE",
                activity.getName() + " expects a boolean value.");
    }

    private String parseInteger(SadhanaActivity activity, Object raw) {
        int val;
        try {
            val = raw instanceof Number n ? n.intValue() : Integer.parseInt(raw.toString().trim());
        } catch (NumberFormatException ex) {
            throw new BadRequestException("INVALID_ACTIVITY_VALUE",
                    activity.getName() + " expects an integer value.");
        }
        checkRange(activity, val);
        return Integer.toString(val);
    }

    private String parseDecimal(SadhanaActivity activity, Object raw) {
        double val;
        try {
            val = raw instanceof Number n ? n.doubleValue() : Double.parseDouble(raw.toString().trim());
        } catch (NumberFormatException ex) {
            throw new BadRequestException("INVALID_ACTIVITY_VALUE",
                    activity.getName() + " expects a numeric value.");
        }
        checkRange(activity, val);
        return Double.toString(val);
    }

    private String parseTime(SadhanaActivity activity, Object raw) {
        try {
            LocalTime t = LocalTime.parse(raw.toString().trim(), HH_MM);
            return t.format(HH_MM);
        } catch (DateTimeParseException ex) {
            throw new BadRequestException("INVALID_ACTIVITY_VALUE",
                    activity.getName() + " expects HH:mm 24-hour time format.");
        }
    }

    private String parseEnum(SadhanaActivity activity, Object raw) {
        String val = raw.toString().trim().toUpperCase();
        List<String> allowed = activity.getAllowedValues() == null
                ? List.of()
                : Arrays.asList(activity.getAllowedValues().split(","));
        if (!allowed.contains(val)) {
            throw new BadRequestException("INVALID_ACTIVITY_VALUE",
                    activity.getName() + " must be one of: " + allowed);
        }
        return val;
    }

    private void checkRange(SadhanaActivity activity, double val) {
        if (activity.getMinValue() != null && val < activity.getMinValue()) {
            throw new BadRequestException("INVALID_ACTIVITY_VALUE",
                    activity.getName() + " must be >= " + activity.getMinValue());
        }
        if (activity.getMaxValue() != null && val > activity.getMaxValue()) {
            throw new BadRequestException("INVALID_ACTIVITY_VALUE",
                    activity.getName() + " must be <= " + activity.getMaxValue());
        }
    }
}
