package com.sadhana.comeback;

import com.sadhana.comeback.ComebackDtos.StatusResponse;
import com.sadhana.common.util.IstTimeUtil;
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
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalTime;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import java.util.concurrent.atomic.AtomicReference;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class ComebackServiceTest {

    @Mock private UserRepository userRepository;
    @Mock private SadhanaEntryRepository entryRepository;
    @Mock private ComebackJourneyRepository journeyRepository;
    @Mock private ComebackEventRepository eventRepository;
    @Mock private SpiritualNotificationPreferenceRepository preferenceRepository;
    @Mock private DeviceFcmTokenRepository tokenRepository;
    @Mock private NotificationRepository notificationRepository;
    @Mock private SpiritualPushSender pushSender;

    private ComebackService service;
    private UUID userId;
    private User user;
    private AtomicReference<ComebackJourney> storedJourney;

    @BeforeEach
    void setUp() {
        userId = UUID.randomUUID();
        user = new User();
        user.setId(userId);
        // Registered 60 days before 2026-12-20 IST
        user.setCreatedAt(LocalDate.of(2026, 10, 20).atStartOfDay(IstTimeUtil.IST_ZONE).toInstant());

        storedJourney = new AtomicReference<>();

        lenient().when(userRepository.findWithDetailsById(userId)).thenReturn(Optional.of(user));
        lenient().when(journeyRepository.save(any(ComebackJourney.class))).thenAnswer(inv -> {
            ComebackJourney j = inv.getArgument(0);
            if (j.getId() == null) j.setId(UUID.randomUUID());
            storedJourney.set(j);
            return j;
        });
        lenient().when(journeyRepository.findFirstByUserIdAndStatusInOrderByStartedAtDesc(eq(userId), any()))
                .thenAnswer(inv -> Optional.ofNullable(storedJourney.get()));
        lenient().when(eventRepository.save(any(ComebackEvent.class))).thenAnswer(inv -> inv.getArgument(0));
        lenient().when(preferenceRepository.findByUserId(userId)).thenReturn(Optional.empty());
        lenient().when(tokenRepository.findByUserId(userId)).thenReturn(List.of());
        lenient().when(notificationRepository.save(any(Notification.class))).thenAnswer(inv -> inv.getArgument(0));

        service = new ComebackService(
                3, userRepository, entryRepository, journeyRepository, eventRepository,
                preferenceRepository, tokenRepository, notificationRepository, pushSender
        );
    }

    private Instant ist(LocalDate date, int hour, int minute) {
        return date.atTime(hour, minute).atZone(IstTimeUtil.IST_ZONE).toInstant();
    }

    private SadhanaEntry entryOn(LocalDate date) {
        SadhanaEntry e = new SadhanaEntry();
        e.setEntryDate(date);
        return e;
    }

    @Test
    void excludesNewUsersYoungerThanThreshold() {
        LocalDate today = LocalDate.of(2026, 12, 20);
        user.setCreatedAt(today.minusDays(2).atStartOfDay(IstTimeUtil.IST_ZONE).toInstant());
        when(entryRepository.findByUserIdOrderByEntryDateAsc(userId)).thenReturn(List.of());

        StatusResponse res = service.getStatus(userId, ist(today, 9, 0));

        assertEquals(ComebackStatus.ACTIVE.name(), res.status());
        assertFalse(res.showWelcomeScreen());
        verify(journeyRepository, never()).save(any());
    }

    @Test
    void oneAndTwoFullDaysAbsentStayActive() {
        LocalDate today = LocalDate.of(2026, 12, 20);

        // 1 full day absent (last activity Dec 18 -> Dec 19 empty)
        when(entryRepository.findByUserIdOrderByEntryDateAsc(userId)).thenReturn(List.of(entryOn(today.minusDays(2))));
        StatusResponse res1 = service.getStatus(userId, ist(today, 9, 0));
        assertFalse(res1.showWelcomeScreen());
        assertEquals(ComebackStatus.ACTIVE.name(), res1.status());

        // 2 full days absent (last activity Dec 17 -> Dec 18, 19 empty)
        when(entryRepository.findByUserIdOrderByEntryDateAsc(userId)).thenReturn(List.of(entryOn(today.minusDays(3))));
        StatusResponse res2 = service.getStatus(userId, ist(today, 9, 0));
        assertFalse(res2.showWelcomeScreen());
        assertEquals(ComebackStatus.ACTIVE.name(), res2.status());
    }

    @Test
    void threeTenAndThirtyDaysAbsentTriggerWelcomeOnce() {
        LocalDate today = LocalDate.of(2026, 12, 20);

        for (int gap : new int[]{4, 11, 31}) {
            storedJourney.set(null);
            when(entryRepository.findByUserIdOrderByEntryDateAsc(userId))
                    .thenReturn(List.of(entryOn(today.minusDays(gap))));

            StatusResponse first = service.getStatus(userId, ist(today, 10, 0));
            assertTrue(first.showWelcomeScreen(), "Expected welcome for gap " + gap);
            assertEquals(ComebackStatus.RETURNING.name(), first.status());

            // Mark shown -> reopening app must NOT re-show welcome screen
            service.markWelcomeShown(userId, ist(today, 10, 1));
            StatusResponse second = service.getStatus(userId, ist(today, 12, 0));
            assertFalse(second.showWelcomeScreen());
            assertEquals(ComebackStatus.RETURNING.name(), second.status());
        }
    }

    @Test
    void nonConsecutiveActivityAdvancesJourneyDayAndResetsConsecutiveMilestones() {
        LocalDate today = LocalDate.of(2026, 12, 20);
        when(entryRepository.findByUserIdOrderByEntryDateAsc(userId))
                .thenReturn(List.of(entryOn(today.minusDays(5))));

        service.getStatus(userId, ist(today, 9, 0));
        // Day 1 -> FIRST_RETURN
        service.onSadhanaActivityRecorded(userId, today, ist(today, 20, 0));
        assertEquals(1, storedJourney.get().getActivityDaysCount());
        assertEquals(1, storedJourney.get().getConsecutiveDaysCount());
        assertTrue(storedJourney.get().completedMilestonesSet().contains("FIRST_RETURN"));

        // Same-day duplicate call is idempotent
        service.onSadhanaActivityRecorded(userId, today, ist(today, 21, 0));
        assertEquals(1, storedJourney.get().getActivityDaysCount());

        // Day 2 (consecutive) -> FINDING_RHYTHM
        service.onSadhanaActivityRecorded(userId, today.plusDays(1), ist(today.plusDays(1), 20, 0));
        assertEquals(2, storedJourney.get().getActivityDaysCount());
        assertEquals(2, storedJourney.get().getConsecutiveDaysCount());
        assertTrue(storedJourney.get().completedMilestonesSet().contains("FINDING_RHYTHM"));

        // Skip 1 day -> Day 3 resumes calmly, consecutive resets to 1 (no failure state)
        service.onSadhanaActivityRecorded(userId, today.plusDays(3), ist(today.plusDays(3), 20, 0));
        assertEquals(3, storedJourney.get().getActivityDaysCount());
        assertEquals(1, storedJourney.get().getConsecutiveDaysCount());
        assertEquals(ComebackStatus.COMEBACK_IN_PROGRESS, storedJourney.get().getStatus());
        assertFalse(storedJourney.get().completedMilestonesSet().contains("RENEWED_DETERMINATION"));
    }

    @Test
    void sevenConsecutiveDaysAwardAllMilestonesAndCompleteJourney() {
        LocalDate today = LocalDate.of(2026, 12, 20);
        when(entryRepository.findByUserIdOrderByEntryDateAsc(userId))
                .thenReturn(List.of(entryOn(today.minusDays(6))));

        service.getStatus(userId, ist(today, 9, 0));
        for (int i = 0; i < 7; i++) {
            service.onSadhanaActivityRecorded(userId, today.plusDays(i), ist(today.plusDays(i), 19, 0));
        }

        ComebackJourney j = storedJourney.get();
        assertEquals(ComebackStatus.COMEBACK_COMPLETED, j.getStatus());
        assertEquals(7, j.getActivityDaysCount());
        assertEquals(7, j.getConsecutiveDaysCount());
        assertNotNull(j.getCompletedAt());
        assertTrue(j.completedMilestonesSet().containsAll(List.of(
                "FIRST_RETURN", "FINDING_RHYTHM", "RENEWED_DETERMINATION", "WEEK_OF_DEVOTION"
        )));
    }

    @Test
    void secondComebackClosesUnfinishedPreviousJourney() {
        LocalDate d0 = LocalDate.of(2026, 12, 10);
        when(entryRepository.findByUserIdOrderByEntryDateAsc(userId))
                .thenReturn(List.of(entryOn(d0.minusDays(5))));
        service.getStatus(userId, ist(d0, 9, 0));
        service.onSadhanaActivityRecorded(userId, d0, ist(d0, 20, 0));
        UUID firstJourneyId = storedJourney.get().getId();

        // 5 full days later with no new entry -> opens new journey and closes old one
        LocalDate later = d0.plusDays(6);
        when(entryRepository.findByUserIdOrderByEntryDateAsc(userId))
                .thenReturn(List.of(entryOn(d0)));
        StatusResponse res = service.getStatus(userId, ist(later, 9, 0));

        assertTrue(res.showWelcomeScreen());
        assertNotEquals(firstJourneyId, res.journeyId());

        ArgumentCaptor<ComebackJourney> captor = ArgumentCaptor.forClass(ComebackJourney.class);
        verify(journeyRepository, atLeast(2)).save(captor.capture());
        assertTrue(captor.getAllValues().stream()
                .anyMatch(j -> j.getId().equals(firstJourneyId) && j.getStatus() == ComebackStatus.CLOSED_SUPERSEDED));
    }

    @Test
    void respectsDisabledNotificationPreferenceAndQuietHours() {
        LocalDate today = LocalDate.of(2026, 12, 20);
        when(entryRepository.findByUserIdOrderByEntryDateAsc(userId))
                .thenReturn(List.of(entryOn(today.minusDays(5))));

        SpiritualNotificationPreference offPref = new SpiritualNotificationPreference();
        offPref.setEnabled(false);
        when(preferenceRepository.findByUserId(userId)).thenReturn(Optional.of(offPref));

        service.getStatus(userId, ist(today, 10, 0));
        verify(notificationRepository, never()).save(any());

        // Now enabled, but during quiet hours (22:00 - 06:00)
        storedJourney.set(null);
        SpiritualNotificationPreference quietPref = new SpiritualNotificationPreference();
        quietPref.setEnabled(true);
        quietPref.setTimezone("Asia/Kolkata");
        quietPref.setQuietHoursStart(LocalTime.of(22, 0));
        quietPref.setQuietHoursEnd(LocalTime.of(6, 0));
        when(preferenceRepository.findByUserId(userId)).thenReturn(Optional.of(quietPref));

        service.getStatus(userId, ist(today, 23, 0));
        verify(notificationRepository, never()).save(any());
    }
}
