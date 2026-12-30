package com.sadhana.comeback;

import com.sadhana.comeback.ComebackDtos.StatusResponse;
import com.sadhana.common.exception.ResourceNotFoundException;
import com.sadhana.common.util.IstTimeUtil;
import com.sadhana.notification.entity.DeviceFcmToken;
import com.sadhana.notification.entity.Notification;
import com.sadhana.notification.repository.DeviceFcmTokenRepository;
import com.sadhana.notification.repository.NotificationRepository;
import com.sadhana.notification.spiritual.SpiritualNotificationPreference;
import com.sadhana.notification.spiritual.SpiritualNotificationPreferenceRepository;
import com.sadhana.notification.spiritual.SpiritualPushSender;
import com.sadhana.sadhana.entity.SadhanaEntry;
import com.sadhana.sadhana.repository.SadhanaEntryRepository;
import com.sadhana.user.entity.User;
import com.sadhana.user.repository.UserRepository;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.time.temporal.ChronoUnit;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;

/**
 * Deterministic, idempotent Comeback Mechanism service.
 * Strictly additive: never modifies locked weeks, scoring, partial-save rules,
 * existing streaks, or leaderboards.
 */
@Service
public class ComebackService {

    private static final List<String> SCRIPTURE_REFS = List.of(
            "BG 2.40", "BG 6.40", "BG 9.31", "NOI 3", "SB 1.2.6"
    );

    private static final Map<Integer, String> JOURNEY_MESSAGES = Map.of(
            1, "Welcome back. Every sincere beginning matters.",
            2, "You're taking another step towards consistency. Keep going.",
            3, "You're finding your rhythm again. Continue with patience.",
            4, "Keep your enthusiasm alive. One sincere step at a time.",
            5, "Your renewed efforts are worth appreciating.",
            6, "Remain grateful and continue your devotional service.",
            7, "A week of renewed Sadhana. Stay humble, grateful and enthusiastic."
    );

    private static final List<ComebackStatus> OPEN_STATUSES = List.of(
            ComebackStatus.INACTIVE,
            ComebackStatus.RETURNING,
            ComebackStatus.COMEBACK_IN_PROGRESS
    );

    private final int thresholdDays;
    private final UserRepository userRepository;
    private final SadhanaEntryRepository entryRepository;
    private final ComebackJourneyRepository journeyRepository;
    private final ComebackEventRepository eventRepository;
    private final SpiritualNotificationPreferenceRepository preferenceRepository;
    private final DeviceFcmTokenRepository tokenRepository;
    private final NotificationRepository notificationRepository;
    private final SpiritualPushSender pushSender;

    public ComebackService(
            @Value("${app.comeback.inactivity-threshold-days:3}") int thresholdDays,
            UserRepository userRepository,
            SadhanaEntryRepository entryRepository,
            ComebackJourneyRepository journeyRepository,
            ComebackEventRepository eventRepository,
            SpiritualNotificationPreferenceRepository preferenceRepository,
            DeviceFcmTokenRepository tokenRepository,
            NotificationRepository notificationRepository,
            SpiritualPushSender pushSender
    ) {
        this.thresholdDays = Math.max(1, thresholdDays);
        this.userRepository = userRepository;
        this.entryRepository = entryRepository;
        this.journeyRepository = journeyRepository;
        this.eventRepository = eventRepository;
        this.preferenceRepository = preferenceRepository;
        this.tokenRepository = tokenRepository;
        this.notificationRepository = notificationRepository;
        this.pushSender = pushSender;
    }

    /**
     * Evaluates inactivity in IST on app open (opening the app is NOT activity).
     * Transitions ACTIVE -> INACTIVE -> RETURNING idempotently.
     */
    @Transactional
    public StatusResponse getStatus(UUID userId, Instant nowUtc) {
        User user = userRepository.findWithDetailsById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User", userId));
        LocalDate todayIst = LocalDateTime.ofInstant(nowUtc, IstTimeUtil.IST_ZONE).toLocalDate();
        LocalDate createdDateIst = user.getCreatedAt() != null
                ? LocalDateTime.ofInstant(user.getCreatedAt(), IstTimeUtil.IST_ZONE).toLocalDate()
                : todayIst;

        List<SadhanaEntry> allEntries = entryRepository.findByUserIdOrderByEntryDateAsc(userId);
        long totalPracticeDays = allEntries.stream().map(SadhanaEntry::getEntryDate).distinct().count();
        LocalDate lastActivityDate = allEntries.isEmpty()
                ? null
                : allEntries.get(allEntries.size() - 1).getEntryDate();
        Double previousWeeklyPct = lastLockedWeekAverage(allEntries);

        // Exclude brand-new users who have not yet been registered thresholdDays.
        long accountAgeDays = ChronoUnit.DAYS.between(createdDateIst, todayIst);
        if (accountAgeDays < thresholdDays) {
            return new StatusResponse(
                    null, ComebackStatus.ACTIVE.name(), false, thresholdDays,
                    lastActivityDate, 0, null, 0, List.of(),
                    totalPracticeDays, previousWeeklyPct, SCRIPTURE_REFS);
        }

        // Full IST days with no activity, NOT counting today.
        LocalDate referenceDate = lastActivityDate != null ? lastActivityDate : createdDateIst;
        long daysWithoutActivity = Math.max(0, ChronoUnit.DAYS.between(referenceDate, todayIst) - (lastActivityDate != null ? 1 : 0));

        Optional<ComebackJourney> openOpt = journeyRepository
                .findFirstByUserIdAndStatusInOrderByStartedAtDesc(userId, OPEN_STATUSES);

        ComebackJourney journey = openOpt.orElse(null);
        boolean isInactiveNow = daysWithoutActivity >= thresholdDays;

        if (isInactiveNow) {
            if (journey == null || journey.getStatus() == ComebackStatus.COMEBACK_IN_PROGRESS) {
                // Close any unfinished previous journey before opening a new one.
                if (journey != null) {
                    journey.setStatus(ComebackStatus.CLOSED_SUPERSEDED);
                    journeyRepository.save(journey);
                }
                journey = new ComebackJourney();
                journey.setUserId(userId);
                journey.setStatus(ComebackStatus.INACTIVE);
                journey.setStartedAt(nowUtc);
                journey.setLastActivityDate(lastActivityDate);
                journey = journeyRepository.save(journey);
                logEvent(userId, journey.getId(), "inactivity_detected", nowUtc, null);
                maybeSendNotification(
                        userId, journey, "INACTIVITY_DETECTED", nowUtc,
                        "Welcome back, devotee 🙏",
                        "Your next sincere step begins today. Begin again with today's Sadhana."
                );
            }

            if (journey.getStatus() == ComebackStatus.INACTIVE) {
                journey.setStatus(ComebackStatus.RETURNING);
            }
            journey.setLastAppOpenAt(nowUtc);
            journey = journeyRepository.save(journey);

            if (!journey.isWelcomeScreenShown()) {
                return new StatusResponse(
                        journey.getId(),
                        journey.getStatus().name(),
                        true,
                        thresholdDays,
                        lastActivityDate,
                        0,
                        null,
                        0,
                        journey.completedMilestonesSet().stream().toList(),
                        totalPracticeDays,
                        previousWeeklyPct,
                        SCRIPTURE_REFS
                );
            }
        }

        if (journey != null) {
            journey.setLastAppOpenAt(nowUtc);
            journeyRepository.save(journey);
            int day = journey.getActivityDaysCount();
            return new StatusResponse(
                    journey.getId(),
                    journey.getStatus().name(),
                    false,
                    thresholdDays,
                    lastActivityDate,
                    day,
                    day >= 1 && day <= 7 ? JOURNEY_MESSAGES.get(day) : null,
                    journey.getConsecutiveDaysCount(),
                    journey.completedMilestonesSet().stream().toList(),
                    totalPracticeDays,
                    previousWeeklyPct,
                    SCRIPTURE_REFS
            );
        }

        return new StatusResponse(
                null, ComebackStatus.ACTIVE.name(), false, thresholdDays,
                lastActivityDate, 0, null, 0, List.of(),
                totalPracticeDays, previousWeeklyPct, SCRIPTURE_REFS);
    }

    @Transactional
    public void markWelcomeShown(UUID userId, Instant nowUtc) {
        journeyRepository.findFirstByUserIdAndStatusInOrderByStartedAtDesc(userId, OPEN_STATUSES)
                .ifPresent(j -> {
                    if (!j.isWelcomeScreenShown()) {
                        j.setWelcomeScreenShown(true);
                        journeyRepository.save(j);
                        logEvent(userId, j.getId(), "screen_shown", nowUtc, null);
                    }
                });
    }

    @Transactional
    public void markWelcomeDismissed(UUID userId, Instant nowUtc) {
        journeyRepository.findFirstByUserIdAndStatusInOrderByStartedAtDesc(userId, OPEN_STATUSES)
                .ifPresent(j -> {
                    j.setWelcomeScreenShown(true);
                    journeyRepository.save(j);
                    logEvent(userId, j.getId(), "screen_dismissed", nowUtc, null);
                });
    }

    @Transactional
    public void markStarted(UUID userId, String mode, Instant nowUtc) {
        journeyRepository.findFirstByUserIdAndStatusInOrderByStartedAtDesc(userId, OPEN_STATUSES)
                .ifPresent(j -> logEvent(userId, j.getId(), "comeback_started", nowUtc,
                        mode != null ? "{\"mode\":\"" + mode + "\"}" : null));
    }

    /**
     * Hook called when a new Sadhana entry is successfully saved (never on edits
     * or locked weeks). Updates Day 1..7 activity count, consecutive milestones,
     * and dispatches at-most-once encouragement notifications.
     */
    @Transactional
    public void onSadhanaActivityRecorded(UUID userId, LocalDate entryDateIst, Instant nowUtc) {
        Optional<ComebackJourney> openOpt = journeyRepository
                .findFirstByUserIdAndStatusInOrderByStartedAtDesc(userId, OPEN_STATUSES);
        if (openOpt.isEmpty()) {
            return;
        }
        ComebackJourney j = openOpt.get();
        if (entryDateIst.equals(j.getLastActivityDate())) {
            return; // Idempotent for same day
        }

        boolean wasFirst = (j.getStatus() == ComebackStatus.INACTIVE
                || j.getStatus() == ComebackStatus.RETURNING);
        LocalDate prevDate = j.getLastActivityDate();

        if (wasFirst) {
            j.setStatus(ComebackStatus.COMEBACK_IN_PROGRESS);
            j.setActivityDaysCount(1);
            j.setConsecutiveDaysCount(1);
            j.setLastActivityDate(entryDateIst);
            if (j.addMilestone(ComebackMilestone.FIRST_RETURN)) {
                logEvent(userId, j.getId(), "milestone_completed", nowUtc, "{\"milestone\":\"FIRST_RETURN\"}");
            }
            logEvent(userId, j.getId(), "first_activity", nowUtc, null);
            maybeSendNotification(
                    userId, j, "FIRST_ACTIVITY", nowUtc,
                    "A beautiful beginning",
                    "One sincere step at a time. Keep moving forward with enthusiasm."
            );
        } else {
            int nextDay = Math.min(7, j.getActivityDaysCount() + 1);
            j.setActivityDaysCount(nextDay);
            boolean consecutive = prevDate != null && entryDateIst.equals(prevDate.plusDays(1));
            int nextConsec = consecutive ? (j.getConsecutiveDaysCount() + 1) : 1;
            j.setConsecutiveDaysCount(nextConsec);
            j.setLastActivityDate(entryDateIst);

            if (nextConsec >= 2 && j.addMilestone(ComebackMilestone.FINDING_RHYTHM)) {
                logEvent(userId, j.getId(), "milestone_completed", nowUtc, "{\"milestone\":\"FINDING_RHYTHM\"}");
                maybeSendNotification(
                        userId, j, "CONSECUTIVE_2", nowUtc,
                        "You're finding your rhythm",
                        "Keep going patiently. Your renewed efforts are worth appreciating."
                );
            }
            if (nextConsec >= 3 && j.addMilestone(ComebackMilestone.RENEWED_DETERMINATION)) {
                logEvent(userId, j.getId(), "milestone_completed", nowUtc, "{\"milestone\":\"RENEWED_DETERMINATION\"}");
                maybeSendNotification(
                        userId, j, "CONSECUTIVE_3", nowUtc,
                        "Keep your enthusiasm alive",
                        "Three days of showing up again. Continue with determination and humility."
                );
            }
            if (nextConsec >= 7 && j.addMilestone(ComebackMilestone.WEEK_OF_DEVOTION)) {
                logEvent(userId, j.getId(), "milestone_completed", nowUtc, "{\"milestone\":\"WEEK_OF_DEVOTION\"}");
                maybeSendNotification(
                        userId, j, "CONSECUTIVE_7", nowUtc,
                        "A week of renewed Sadhana",
                        "Celebrate your renewed consistency with gratitude. Keep serving sincerely."
                );
            }

            if (nextDay >= 7) {
                j.setStatus(ComebackStatus.COMEBACK_COMPLETED);
                j.setCompletedAt(nowUtc);
                logEvent(userId, j.getId(), "journey_completed", nowUtc, null);
            }
        }
        journeyRepository.save(j);
    }

    private void maybeSendNotification(
            UUID userId,
            ComebackJourney journey,
            String key,
            Instant nowUtc,
            String title,
            String body
    ) {
        if (!journey.markNotificationSent(key)) {
            return; // At most once per journey
        }
        SpiritualNotificationPreference pref = preferenceRepository.findByUserId(userId)
                .orElseGet(SpiritualNotificationPreference::new);
        if (!pref.isEnabled()) {
            return;
        }
        ZoneId zone = ZoneId.of(pref.getTimezone());
        if (pref.isWithinQuietHours(
                LocalDateTime.ofInstant(nowUtc, zone).toLocalTime(),
                pref.getQuietHoursStart(),
                pref.getQuietHoursEnd())) {
            return;
        }
        notificationRepository.save(new Notification(userId, title, body, "COMEBACK_ENCOURAGEMENT", false));
        List<String> tokens = tokenRepository.findByUserId(userId).stream()
                .map(DeviceFcmToken::getToken)
                .toList();
        pushSender.send(userId, tokens, title, body, "/comeback/welcome", journey.getId());
    }

    private Double lastLockedWeekAverage(List<SadhanaEntry> entries) {
        List<SadhanaEntry> locked = entries.stream().filter(SadhanaEntry::isLocked).toList();
        if (locked.isEmpty()) return null;
        return locked.stream().mapToDouble(SadhanaEntry::getCalculatedScore).average()
                .stream().map(v -> Math.round(v * 100.0) / 100.0).boxed().findFirst().orElse(null);
    }

    private void logEvent(UUID userId, UUID journeyId, String type, Instant at, String meta) {
        eventRepository.save(new ComebackEvent(userId, journeyId, type, at, meta));
    }
}
