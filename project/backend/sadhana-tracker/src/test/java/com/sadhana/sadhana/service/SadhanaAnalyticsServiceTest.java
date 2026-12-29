package com.sadhana.sadhana.service;

import com.sadhana.centre.entity.Centre;
import com.sadhana.common.exception.ForbiddenOperationException;
import com.sadhana.common.util.IstTimeUtil;
import com.sadhana.group.entity.SadhanaGroup;
import com.sadhana.preacher.service.PreacherV2ServiceImpl;
import com.sadhana.sadhana.dto.AnalyticsPeriod;
import com.sadhana.sadhana.dto.SadhanaAnalyticsResponse;
import com.sadhana.sadhana.entity.SadhanaEntry;
import com.sadhana.sadhana.entity.SadhanaEntryActivity;
import com.sadhana.sadhana.repository.SadhanaEntryRepository;
import com.sadhana.user.entity.AccountStatus;
import com.sadhana.user.entity.ResidenceStatus;
import com.sadhana.user.entity.User;
import com.sadhana.user.entity.UserRole;
import com.sadhana.user.repository.UserRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.lang.reflect.Field;
import java.time.DayOfWeek;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class SadhanaAnalyticsServiceTest {

    @Mock
    private UserRepository userRepository;

    @Mock
    private SadhanaEntryRepository entryRepository;

    private SadhanaAnalyticsServiceImpl analyticsService;
    private SadhanaScoringSpec scoringSpec;

    @BeforeEach
    void setUp() {
        scoringSpec = new SadhanaScoringSpec();
        analyticsService = new SadhanaAnalyticsServiceImpl(userRepository, entryRepository, scoringSpec);
    }

    @Test
    void returnsNineSlicesAndIncludesStudyHoursForArjuna() throws Exception {
        User devotee = buildUser(UUID.randomUUID(), "ARJUNA", "Arjuna", UUID.randomUUID(), null, UserRole.DEVOTEE);
        SadhanaEntry entry = buildEntry(devotee, IstTimeUtil.todayIst().minusDays(2), true, 5.0);

        when(userRepository.findWithDetailsById(devotee.getId())).thenReturn(Optional.of(devotee));
        when(entryRepository.findWithActivitiesByUserIdAndEntryDateBetweenOrderByEntryDateAsc(
                eq(devotee.getId()), any(), any())).thenReturn(List.of(entry));
        when(entryRepository.findByUserIdOrderByEntryDateAsc(devotee.getId())).thenReturn(List.of(entry));
        when(entryRepository.findByCentreIdAndLockedTrueAndWeekStartDate(any(), any())).thenReturn(List.of(entry));

        SadhanaAnalyticsResponse response = analyticsService.getAnalytics(devotee.getId(), AnalyticsPeriod.EIGHT_WEEKS);

        assertEquals(9, response.wheelSlices().size());
        assertTrue(response.activities().stream().anyMatch(a -> "STUDY_HOURS".equals(a.code())));
        assertEquals(devotee.getId(), response.devoteeId());
    }

    @Test
    void omitsStudyHoursForYudhishtirGroup() throws Exception {
        User devotee = buildUser(UUID.randomUUID(), "YUDHISHTIR", "Yudhishtir", UUID.randomUUID(), null, UserRole.DEVOTEE);
        SadhanaEntry entry = buildEntry(devotee, IstTimeUtil.todayIst().minusDays(2), true, 5.0);

        when(userRepository.findWithDetailsById(devotee.getId())).thenReturn(Optional.of(devotee));
        when(entryRepository.findWithActivitiesByUserIdAndEntryDateBetweenOrderByEntryDateAsc(
                eq(devotee.getId()), any(), any())).thenReturn(List.of(entry));
        when(entryRepository.findByUserIdOrderByEntryDateAsc(devotee.getId())).thenReturn(List.of(entry));
        when(entryRepository.findByCentreIdAndLockedTrueAndWeekStartDate(any(), any())).thenReturn(List.of(entry));

        SadhanaAnalyticsResponse response = analyticsService.getAnalytics(devotee.getId(), AnalyticsPeriod.FOUR_WEEKS);

        assertEquals(9, response.wheelSlices().size());
        assertFalse(response.activities().stream().anyMatch(a -> "STUDY_HOURS".equals(a.code())));
        assertTrue(response.dailyPoints().stream()
                .flatMap(d -> d.activities().stream())
                .noneMatch(a -> "STUDY_HOURS".equals(a.activityCode())));
    }

    @Test
    void preacherCanViewAssignedCounseleeFromAnotherCentreButNotOutOfScopeDevotee() throws Exception {
        UUID centreA = UUID.randomUUID();
        UUID centreB = UUID.randomUUID();
        UUID centreC = UUID.randomUUID();
        User preacher = buildUser(UUID.randomUUID(), "ARJUNA", "Arjuna", centreA, null, UserRole.PREACHER);
        User counseleeOtherCentre = buildUser(UUID.randomUUID(), "ARJUNA", "Arjuna", centreB, preacher, UserRole.DEVOTEE);
        User unrelatedDevotee = buildUser(UUID.randomUUID(), "ARJUNA", "Arjuna", centreC, null, UserRole.DEVOTEE);

        when(userRepository.findWithDetailsById(preacher.getId())).thenReturn(Optional.of(preacher));
        when(userRepository.findWithDetailsById(counseleeOtherCentre.getId())).thenReturn(Optional.of(counseleeOtherCentre));
        when(userRepository.findWithDetailsById(unrelatedDevotee.getId())).thenReturn(Optional.of(unrelatedDevotee));
        when(entryRepository.findWithActivitiesByUserIdAndEntryDateBetweenOrderByEntryDateAsc(
                eq(counseleeOtherCentre.getId()), any(), any())).thenReturn(List.of());
        when(entryRepository.findByUserIdOrderByEntryDateAsc(counseleeOtherCentre.getId())).thenReturn(List.of());

        PreacherV2ServiceImpl preacherV2 = new PreacherV2ServiceImpl(
                userRepository, null, null, null, null, analyticsService,
                null, null, null, null, null, null, null, null);

        SadhanaAnalyticsResponse allowed = preacherV2.getDevoteeAnalytics(
                preacher.getId(), counseleeOtherCentre.getId(), AnalyticsPeriod.EIGHT_WEEKS);
        assertEquals(counseleeOtherCentre.getId(), allowed.devoteeId());

        assertThrows(ForbiddenOperationException.class, () ->
                preacherV2.getDevoteeAnalytics(preacher.getId(), unrelatedDevotee.getId(), AnalyticsPeriod.EIGHT_WEEKS));
    }

    private User buildUser(UUID id, String groupCode, String groupName, UUID centreId, User counsellor, UserRole role)
            throws Exception {
        Centre centre = new Centre();
        setId(centre, centreId);
        centre.setName("Test Centre");

        SadhanaGroup group = new SadhanaGroup();
        setId(group, UUID.randomUUID());
        group.setCode(groupCode);
        group.setName(groupName);

        User user = new User();
        setId(user, id);
        user.setUniqueId("GGD-00001");
        user.setFullName("Test User");
        user.setCentre(centre);
        user.setGroup(group);
        user.setCounsellor(counsellor);
        user.setRole(role);
        user.setAccountStatus(AccountStatus.ACTIVE);
        user.setResidenceStatus(ResidenceStatus.ACTIVE_RESIDENT);
        return user;
    }

    private SadhanaEntry buildEntry(User devotee, LocalDate date, boolean locked, double cardMarks) {
        SadhanaEntry entry = new SadhanaEntry();
        entry.setUserId(devotee.getId());
        entry.setCentreId(devotee.getCentre().getId());
        entry.setGroupCode(devotee.getGroup().getCode());
        entry.setEntryDate(date);
        entry.setWeekStartDate(date.with(DayOfWeek.MONDAY));
        entry.setLocked(locked);
        entry.setCardFillingMarks(cardMarks);
        entry.setCalculatedScore(80.0);

        SadhanaEntryActivity wake = new SadhanaEntryActivity();
        wake.setActivityCode("WAKE_UP_TIME");
        wake.setActivityName("Wake Up");
        wake.setRawValue("04:00");
        wake.setCalculatedMarks(20.0);

        SadhanaEntryActivity study = new SadhanaEntryActivity();
        study.setActivityCode("STUDY_HOURS");
        study.setActivityName("Study Hours");
        study.setRawValue("4.0");
        study.setCalculatedMarks(7.0);

        entry.replaceActivities(List.of(wake, study));
        return entry;
    }

    private void setId(Object entity, UUID id) throws Exception {
        Class<?> clazz = entity.getClass();
        while (clazz != null) {
            try {
                Field f = clazz.getDeclaredField("id");
                f.setAccessible(true);
                f.set(entity, id);
                return;
            } catch (NoSuchFieldException ignored) {
                clazz = clazz.getSuperclass();
            }
        }
        throw new IllegalStateException("No id field on " + entity.getClass());
    }
}
