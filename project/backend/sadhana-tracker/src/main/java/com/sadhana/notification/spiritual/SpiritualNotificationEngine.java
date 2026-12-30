package com.sadhana.notification.spiritual;

import org.springframework.stereotype.Component;

import java.time.Duration;
import java.time.Instant;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;

/**
 * Pure deterministic selection engine for compassionate, scripture-inspired
 * Sadhana encouragement notifications.
 */
@Component
public class SpiritualNotificationEngine {

    private static final Duration DEFAULT_COOLDOWN = Duration.ofDays(7);

    public record SignalInput(
            int consecutiveMissedDays,
            int incompleteActivitiesToday,
            int decliningWeeksCount,
            boolean recentGoodWeek,
            int lateSubmissionsLastWeek,
            boolean decliningHearingOrChanting,
            LocalTime typicalBedtime,
            LocalTime typicalWakeTime
    ) {}

    public List<SpiritualCategory> detectCandidateCategories(SignalInput s) {
        List<SpiritualCategory> candidates = new ArrayList<>();
        if (s.consecutiveMissedDays() >= 2) {
            candidates.add(SpiritualCategory.MISSING_DAYS);
        }
        if (s.decliningHearingOrChanting()) {
            candidates.add(SpiritualCategory.DISCONNECTION);
        }
        if (s.decliningWeeksCount() >= 2) {
            candidates.add(SpiritualCategory.DISCOURAGEMENT);
        }
        if (s.incompleteActivitiesToday() >= 5) {
            candidates.add(SpiritualCategory.OVERWHELMED);
        }
        if (s.incompleteActivitiesToday() >= 3 && s.incompleteActivitiesToday() < 5) {
            candidates.add(SpiritualCategory.GUILT);
        }
        if (s.lateSubmissionsLastWeek() >= 3) {
            candidates.add(SpiritualCategory.LAZINESS);
        }
        if (s.recentGoodWeek()) {
            candidates.add(SpiritualCategory.PRIDE);
        }
        candidates.sort(Comparator.comparingInt(SpiritualCategory::priority));
        return candidates;
    }

    public Optional<SpiritualNotificationTemplate> selectNext(
            SignalInput signals,
            SpiritualNotificationPreference prefs,
            List<SpiritualNotificationHistory> history,
            List<SpiritualNotificationTemplate> approvedLibrary,
            LocalDateTime nowLocal,
            Instant nowUtc,
            long sentTodayCount
    ) {
        if (!prefs.isEnabled()) {
            return Optional.empty();
        }
        if (sentTodayCount >= prefs.getDailyLimit()) {
            return Optional.empty();
        }

        LocalTime quietStart = (prefs.isAutoAdaptFromActivity() && signals.typicalBedtime() != null)
                ? signals.typicalBedtime() : prefs.getQuietHoursStart();
        LocalTime quietEnd = (prefs.isAutoAdaptFromActivity() && signals.typicalWakeTime() != null)
                ? signals.typicalWakeTime() : prefs.getQuietHoursEnd();
        if (prefs.isWithinQuietHours(nowLocal.toLocalTime(), quietStart, quietEnd)) {
            return Optional.empty();
        }

        Set<SpiritualCategory> enabled = prefs.enabledCategorySet();
        List<SpiritualCategory> eligible = detectCandidateCategories(signals).stream()
                .filter(enabled::contains)
                .toList();
        if (eligible.isEmpty()) {
            return Optional.empty();
        }

        SpiritualCategory target = eligible.get(0);
        List<SpiritualNotificationTemplate> pool = approvedLibrary.stream()
                .filter(t -> t.isActive()
                        && "APPROVED".equalsIgnoreCase(t.getApprovalStatus())
                        && t.getCategory() == target)
                .toList();
        if (pool.isEmpty()) {
            return Optional.empty();
        }

        Map<UUID, Instant> lastSentByTemplate = new HashMap<>();
        for (SpiritualNotificationHistory h : history) {
            lastSentByTemplate.merge(h.getTemplateId(), h.getSentAt(),
                    (a, b) -> a.isAfter(b) ? a : b);
        }

        // 1. Prefer completely unseen templates
        List<SpiritualNotificationTemplate> unseen = pool.stream()
                .filter(t -> !lastSentByTemplate.containsKey(t.getId()))
                .toList();
        if (!unseen.isEmpty()) {
            return Optional.of(unseen.get(0));
        }

        // 2. Otherwise prefer templates outside the 7-day cooldown, oldest first
        List<SpiritualNotificationTemplate> outsideCooldown = pool.stream()
                .filter(t -> Duration.between(lastSentByTemplate.get(t.getId()), nowUtc).compareTo(DEFAULT_COOLDOWN) >= 0)
                .sorted(Comparator.comparing(t -> lastSentByTemplate.get(t.getId())))
                .toList();
        if (!outsideCooldown.isEmpty()) {
            return Optional.of(outsideCooldown.get(0));
        }

        // 3. Fallback when exhausted: rotate to least-recently sent
        return pool.stream()
                .min(Comparator.comparing(t -> lastSentByTemplate.get(t.getId())));
    }
}
