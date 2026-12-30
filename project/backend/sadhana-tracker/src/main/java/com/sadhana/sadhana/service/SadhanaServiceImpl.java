package com.sadhana.sadhana.service;

import com.sadhana.comeback.ComebackService;
import com.sadhana.common.exception.BadRequestException;
import com.sadhana.common.exception.BusinessConflictException;
import com.sadhana.common.exception.ForbiddenOperationException;
import com.sadhana.common.exception.ResourceNotFoundException;
import com.sadhana.common.util.IstTimeUtil;
import com.sadhana.sadhana.dto.CategoryScoreSummaryResponse;
import com.sadhana.sadhana.dto.SadhanaActivityDefinitionResponse;
import com.sadhana.sadhana.dto.SadhanaActivityInput;
import com.sadhana.sadhana.dto.SadhanaEntryCorrectRequest;
import com.sadhana.sadhana.dto.SadhanaEntryCreateRequest;
import com.sadhana.sadhana.dto.SadhanaEntryResponse;
import com.sadhana.sadhana.dto.SadhanaMapper;
import com.sadhana.sadhana.dto.SadhanaScoreSummaryResponse;
import com.sadhana.sadhana.dto.SadhanaStatsResponse;
import com.sadhana.sadhana.dto.SadhanaWeekResponse;
import com.sadhana.sadhana.dto.WeeklyTargetProgressResponse;
import com.sadhana.sadhana.entity.ActivityValueType;
import com.sadhana.sadhana.entity.SadhanaActivity;
import com.sadhana.sadhana.entity.SadhanaCategory;
import com.sadhana.sadhana.entity.SadhanaEntry;
import com.sadhana.sadhana.entity.SadhanaEntryActivity;
import com.sadhana.sadhana.entity.SadhanaEntryAudit;
import com.sadhana.sadhana.repository.SadhanaActivityRepository;
import com.sadhana.sadhana.repository.SadhanaEntryAuditRepository;
import com.sadhana.sadhana.repository.SadhanaEntryRepository;
import com.sadhana.security.AuthenticatedUser;
import com.sadhana.user.dto.AuditHistoryItemResponse;
import com.sadhana.user.entity.User;
import com.sadhana.user.repository.UserRepository;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;

@Service
public class SadhanaServiceImpl implements SadhanaService {

    private final SadhanaActivityRepository activityRepository;
    private final SadhanaEntryRepository entryRepository;
    private final SadhanaEntryAuditRepository auditRepository;
    private final UserRepository userRepository;
    private final SadhanaScoringEngine scoringEngine;
    private final SadhanaScoringSpec scoringSpec;
    private final SadhanaMapper mapper;
    private final ComebackService comebackService;

    public SadhanaServiceImpl(
            SadhanaActivityRepository activityRepository,
            SadhanaEntryRepository entryRepository,
            SadhanaEntryAuditRepository auditRepository,
            UserRepository userRepository,
            SadhanaScoringEngine scoringEngine,
            SadhanaScoringSpec scoringSpec,
            SadhanaMapper mapper,
            ComebackService comebackService
    ) {
        this.activityRepository = activityRepository;
        this.entryRepository = entryRepository;
        this.auditRepository = auditRepository;
        this.userRepository = userRepository;
        this.scoringEngine = scoringEngine;
        this.scoringSpec = scoringSpec;
        this.mapper = mapper;
        this.comebackService = comebackService;
    }

    @Override
    @Transactional(readOnly = true)
    public List<SadhanaActivityDefinitionResponse> listActivities(UUID userId) {
        User user = userRepository.findWithDetailsById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User", userId));
        String groupCode = user.getGroup() != null ? user.getGroup().getCode() : "ARJUNA";
        return activityRepository.findByActiveTrueOrderByDisplayOrderAsc().stream()
                .filter(act -> scoringSpec.isApplicableToGroup(act.getCode(), groupCode))
                .map(act -> mapper.toDefinitionResponse(act, groupCode, scoringSpec))
                .toList();
    }

    @Override
    @Transactional(readOnly = true)
    public SadhanaWeekResponse getCurrentWeek(UUID userId) {
        LocalDate weekStart = IstTimeUtil.weekStartMonday(IstTimeUtil.todayIst());
        return getWeek(userId, weekStart);
    }

    @Override
    @Transactional(readOnly = true)
    public SadhanaWeekResponse getWeek(UUID userId, LocalDate weekStartDate) {
        LocalDate normalizedStart = IstTimeUtil.weekStartMonday(weekStartDate);
        LocalDate weekEnd = IstTimeUtil.weekEndSunday(normalizedStart);

        Map<UUID, ActivityValueType> typeMap = loadActivityTypeMap();
        List<SadhanaEntry> entries = entryRepository.findWeekEntriesWithActivities(userId, normalizedStart);

        boolean locked = IstTimeUtil.isWeekLocked(normalizedStart, Instant.now())
                || entries.stream().anyMatch(SadhanaEntry::isLocked);
        Instant lockedAt = entries.stream()
                .map(SadhanaEntry::getLockedAt)
                .filter(java.util.Objects::nonNull)
                .findFirst()
                .orElse(locked ? IstTimeUtil.weeklyLockDeadlineUtc(normalizedStart) : null);

        User user = userRepository.findWithDetailsById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User", userId));
        String groupCode = !entries.isEmpty()
                ? entries.get(0).getGroupCode()
                : (user.getGroup() != null ? user.getGroup().getCode() : "ARJUNA");

        List<SadhanaActivity> activeActivities = activityRepository.findByActiveTrueOrderByDisplayOrderAsc().stream()
                .filter(a -> scoringSpec.isApplicableToGroup(a.getCode(), groupCode))
                .toList();
        Map<String, SadhanaCategory> categoryByCode = activeActivities.stream()
                .collect(Collectors.toMap(SadhanaActivity::getCode, SadhanaActivity::getCategory));

        List<CategoryScoreSummaryResponse> categorySummaries =
                scoringSpec.buildCategorySummaries(groupCode, entries, categoryByCode);
        double finalWeeklyPercentage = scoringSpec.computeFinalWeeklyPercentage(categorySummaries);
        List<WeeklyTargetProgressResponse> weeklyTargetProgress =
                scoringSpec.buildWeeklyTargetProgress(groupCode, entries, activeActivities);

        double total = entries.stream().mapToDouble(SadhanaEntry::getCalculatedScore).sum();
        List<SadhanaEntryResponse> responseEntries = entries.stream()
                .map(e -> mapper.toEntryResponse(e, typeMap))
                .toList();

        return new SadhanaWeekResponse(
                normalizedStart,
                weekEnd,
                locked,
                lockedAt,
                mapper.roundTwoDecimals(total),
                finalWeeklyPercentage,
                SadhanaScoringSpec.CONFIG_VERSION,
                categorySummaries,
                weeklyTargetProgress,
                responseEntries
        );
    }

    @Override
    @Transactional
    public SadhanaEntryResponse submitEntry(UUID userId, SadhanaEntryCreateRequest request) {
        LocalDate todayIst = IstTimeUtil.todayIst();
        if (request.entryDate().isAfter(todayIst)) {
            throw new BadRequestException(
                    "FUTURE_DATE_NOT_ALLOWED", "Cannot submit a Sadhana entry for a future date.");
        }
        if (entryRepository.existsByUserIdAndEntryDate(userId, request.entryDate())) {
            throw new BusinessConflictException(
                    "ENTRY_ALREADY_EXISTS",
                    "A Sadhana entry already exists for " + request.entryDate() + ". Use PATCH to correct it.");
        }

        User user = userRepository.findWithDetailsById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User", userId));
        if (user.getGroup() == null) {
            throw new BusinessConflictException(
                    "GROUP_NOT_ASSIGNED", "User must belong to a Sadhana group before submitting entries.");
        }

        Instant now = Instant.now();
        if (IstTimeUtil.isWeekLocked(request.entryDate(), now)) {
            throw new BusinessConflictException(
                    "WEEK_PERMANENTLY_LOCKED",
                    "This Sadhana week is permanently locked (past Tuesday 00:00 IST) and cannot accept new entries.");
        }
        double cardMarks = IstTimeUtil.isEligibleForCardFillingMarks(request.entryDate(), now) ? 5.0 : 0.0;

        String groupCode = user.getGroup().getCode();
        Map<UUID, SadhanaActivity> activityMap = loadActiveActivityMap();

        SadhanaEntry entry = new SadhanaEntry();
        entry.setUserId(userId);
        entry.setCentreId(user.getCentre().getId());
        entry.setGroupCode(groupCode);
        entry.setEntryDate(request.entryDate());
        entry.setWeekStartDate(IstTimeUtil.weekStartMonday(request.entryDate()));
        entry.setSubmittedAt(now);
        entry.setCardFillingMarks(cardMarks);
        entry.setRemarks(request.remarks() != null ? request.remarks().trim() : null);
        entry.setLocked(false);
        entry.setLockedAt(null);

        List<SadhanaEntryActivity> scoredActivities = scoreActivities(groupCode, request.activities(), activityMap);
        entry.replaceActivities(scoredActivities);
        double totalScore = cardMarks + scoredActivities.stream()
                .mapToDouble(SadhanaEntryActivity::getCalculatedMarks)
                .sum();
        entry.setCalculatedScore(totalScore);

        SadhanaEntry saved = entryRepository.save(entry);
        comebackService.onSadhanaActivityRecorded(userId, saved.getEntryDate(), Instant.now());
        return mapper.toEntryResponse(saved, toTypeMap(activityMap));
    }

    @Override
    @Transactional
    public SadhanaEntryResponse correctEntry(
            UUID userId, UUID entryId, SadhanaEntryCorrectRequest request) {
        SadhanaEntry entry = entryRepository.findWithActivitiesById(entryId)
                .orElseThrow(() -> new ResourceNotFoundException("SadhanaEntry", entryId));

        if (!entry.getUserId().equals(userId)) {
            throw new ForbiddenOperationException(
                    "FORBIDDEN", "You cannot modify another devotee's Sadhana entry.");
        }

        Instant now = Instant.now();
        if (entry.isLocked() || IstTimeUtil.isWeekLocked(entry.getEntryDate(), now)) {
            throw new BusinessConflictException(
                    "WEEK_PERMANENTLY_LOCKED",
                    "This Sadhana week is permanently locked (past Monday 11:59 PM IST) and cannot be edited.");
        }

        User user = userRepository.findById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User", userId));

        String originalSnapshot = serializeSnapshot(entry);
        Map<UUID, SadhanaActivity> activityMap = loadActiveActivityMap();
        List<SadhanaEntryActivity> scoredActivities =
                scoreActivities(entry.getGroupCode(), request.activities(), activityMap);

        entry.replaceActivities(scoredActivities);
        if (request.remarks() != null) {
            entry.setRemarks(request.remarks().trim());
        }
        // Preserve original submittedAt and original cardFillingMarks!
        double recalculated = entry.getCardFillingMarks() + scoredActivities.stream()
                .mapToDouble(SadhanaEntryActivity::getCalculatedMarks)
                .sum();
        entry.setCalculatedScore(recalculated);

        SadhanaEntry saved = entryRepository.save(entry);
        String correctedSnapshot = serializeSnapshot(saved);

        auditRepository.save(new SadhanaEntryAudit(
                saved.getId(),
                "CORRECTED",
                user.getId(),
                user.getFullName(),
                originalSnapshot,
                correctedSnapshot,
                request.correctionReason() != null ? request.correctionReason().trim() : null
        ));

        return mapper.toEntryResponse(saved, toTypeMap(activityMap));
    }

    @Override
    @Transactional(readOnly = true)
    public List<AuditHistoryItemResponse> getEntryAuditHistory(UUID entryId, AuthenticatedUser actor) {
        SadhanaEntry entry = entryRepository.findWithActivitiesById(entryId)
                .orElseThrow(() -> new ResourceNotFoundException("SadhanaEntry", entryId));

        boolean isOwner = entry.getUserId().equals(actor.userId());
        boolean isPreacher = "PREACHER".equals(actor.role());
        if (!isOwner && !isPreacher) {
            throw new ForbiddenOperationException(
                    "FORBIDDEN", "You do not have permission to view this entry's audit history.");
        }
        if (!isOwner && isPreacher) {
            User owner = userRepository.findWithDetailsById(entry.getUserId())
                    .orElseThrow(() -> new ResourceNotFoundException("User", entry.getUserId()));
            boolean isAssignedCounsellor = owner.getCounsellor() != null
                    && owner.getCounsellor().getId().equals(actor.userId());
            boolean isSameCentreResident = owner.getCentre().getId().equals(actor.centreId());
            if (!isAssignedCounsellor && !isSameCentreResident) {
                throw new ForbiddenOperationException(
                        "FORBIDDEN", "You can only view audit history within your monitoring scope.");
            }
        }

        return auditRepository.findByEntryIdOrderByCreatedAtDesc(entryId).stream()
                .map(mapper::toAuditResponse)
                .toList();
    }

    @Override
    @Transactional(readOnly = true)
    public Page<SadhanaEntryResponse> getHistory(
            UUID userId, LocalDate fromDate, LocalDate toDate, Pageable pageable) {
        Map<UUID, ActivityValueType> typeMap = loadActivityTypeMap();
        Page<SadhanaEntry> page = (fromDate != null && toDate != null)
                ? entryRepository.findByUserIdAndEntryDateBetweenOrderByEntryDateDesc(
                        userId, fromDate, toDate, pageable)
                : entryRepository.findByUserIdOrderByEntryDateDesc(userId, pageable);

        return page.map(e -> mapper.toEntryResponse(e, typeMap));
    }

    @Override
    @Transactional(readOnly = true)
    public SadhanaScoreSummaryResponse getScoreSummary(UUID userId) {
        LocalDate todayIst = IstTimeUtil.todayIst();
        LocalDate currentWeekStart = IstTimeUtil.weekStartMonday(todayIst);

        SadhanaWeekResponse currentWeek = getWeek(userId, currentWeekStart);
        double currentWeekScore = currentWeek.finalWeeklyPercentage();

        LocalDate monthStart = todayIst.withDayOfMonth(1);
        LocalDate monthEnd = todayIst.withDayOfMonth(todayIst.lengthOfMonth());
        List<SadhanaEntry> lockedMonthEntries = entryRepository
                .findByUserIdAndLockedTrueAndEntryDateBetween(userId, monthStart, monthEnd);

        Map<String, SadhanaCategory> categoryByCode = activityRepository.findByActiveTrueOrderByDisplayOrderAsc()
                .stream()
                .collect(Collectors.toMap(SadhanaActivity::getCode, SadhanaActivity::getCategory));

        Map<LocalDate, List<SadhanaEntry>> byWeek = lockedMonthEntries.stream()
                .collect(Collectors.groupingBy(SadhanaEntry::getWeekStartDate));

        double monthlyAverage = byWeek.isEmpty()
                ? 0.0
                : byWeek.values().stream()
                        .mapToDouble(weekEntries -> {
                            String grp = weekEntries.get(0).getGroupCode();
                            return scoringSpec.computeFinalWeeklyPercentage(
                                    scoringSpec.buildCategorySummaries(grp, weekEntries, categoryByCode));
                        })
                        .average()
                        .orElse(0.0);

        return new SadhanaScoreSummaryResponse(
                mapper.roundTwoDecimals(currentWeekScore),
                mapper.roundTwoDecimals(monthlyAverage)
        );
    }

    @Override
    @Transactional(readOnly = true)
    public SadhanaStatsResponse getMyStats(UUID userId) {
        LocalDate todayIst = IstTimeUtil.todayIst();
        List<SadhanaEntry> allEntries = entryRepository.findByUserIdOrderByEntryDateAsc(userId);
        Set<LocalDate> filledDates = allEntries.stream()
                .map(SadhanaEntry::getEntryDate)
                .collect(Collectors.toSet());

        int totalDaysFilled = filledDates.size();

        int bestStreak = 0;
        int run = 0;
        LocalDate prev = null;
        for (SadhanaEntry entry : allEntries) {
            LocalDate d = entry.getEntryDate();
            if (prev != null && d.equals(prev)) {
                continue;
            }
            run = (prev != null && d.equals(prev.plusDays(1))) ? run + 1 : 1;
            if (run > bestStreak) {
                bestStreak = run;
            }
            prev = d;
        }

        int currentStreak = 0;
        LocalDate cursor = filledDates.contains(todayIst)
                ? todayIst
                : (filledDates.contains(todayIst.minusDays(1)) ? todayIst.minusDays(1) : null);
        while (cursor != null && filledDates.contains(cursor)) {
            currentStreak++;
            cursor = cursor.minusDays(1);
        }

        LocalDate monthStart = todayIst.withDayOfMonth(1);
        int daysFilledInMonth = (int) filledDates.stream()
                .filter(d -> !d.isBefore(monthStart) && !d.isAfter(todayIst))
                .count();
        int eligibleDaysInMonth = (int) ChronoUnit.DAYS.between(monthStart, todayIst) + 1;
        double monthlyConsistency = eligibleDaysInMonth > 0
                ? mapper.roundTwoDecimals((daysFilledInMonth * 100.0) / eligibleDaysInMonth)
                : 0.0;

        LocalDate prevMonthStart = monthStart.minusMonths(1);
        LocalDate prevMonthEnd = monthStart.minusDays(1);
        int prevMonthDaysFilled = (int) filledDates.stream()
                .filter(d -> !d.isBefore(prevMonthStart) && !d.isAfter(prevMonthEnd))
                .count();

        return new SadhanaStatsResponse(
                currentStreak,
                bestStreak,
                totalDaysFilled,
                daysFilledInMonth,
                eligibleDaysInMonth,
                monthlyConsistency,
                prevMonthDaysFilled,
                todayIst
        );
    }

    private List<SadhanaEntryActivity> scoreActivities(
            String groupCode,
            List<SadhanaActivityInput> inputs,
            Map<UUID, SadhanaActivity> activityMap
    ) {
        Set<UUID> requiredIds = activityMap.values().stream()
                .filter(a -> scoringSpec.isApplicableToGroup(a.getCode(), groupCode))
                .map(SadhanaActivity::getId)
                .collect(Collectors.toSet());
        Set<UUID> submittedIds = new HashSet<>();

        List<SadhanaEntryActivity> result = new ArrayList<>();
        for (SadhanaActivityInput input : inputs) {
            SadhanaActivity def = activityMap.get(input.activityId());
            if (def == null) {
                throw new ResourceNotFoundException("SadhanaActivity", input.activityId());
            }
            if (!scoringSpec.isApplicableToGroup(def.getCode(), groupCode)) {
                continue;
            }
            submittedIds.add(def.getId());
            String normalized = scoringEngine.validateAndNormalize(def, input.value());
            double marks = scoringEngine.calculateActivityMarks(groupCode, def, normalized);

            SadhanaEntryActivity item = new SadhanaEntryActivity();
            item.setActivityId(def.getId());
            item.setActivityCode(def.getCode());
            item.setActivityName(def.getName());
            item.setRawValue(normalized);
            item.setCalculatedMarks(marks);
            result.add(item);
        }
        if (!submittedIds.containsAll(requiredIds)) {
            throw new BadRequestException(
                    "PARTIAL_ENTRY_NOT_ALLOWED",
                    "All applicable Sadhana activities must be submitted (use explicit notDoneValue when not performed).");
        }
        return result;
    }

    private Map<UUID, SadhanaActivity> loadActiveActivityMap() {
        return activityRepository.findByActiveTrueOrderByDisplayOrderAsc().stream()
                .collect(Collectors.toMap(SadhanaActivity::getId, a -> a));
    }

    private Map<UUID, ActivityValueType> loadActivityTypeMap() {
        return toTypeMap(loadActiveActivityMap());
    }

    private Map<UUID, ActivityValueType> toTypeMap(Map<UUID, SadhanaActivity> activityMap) {
        return activityMap.values().stream()
                .collect(Collectors.toMap(SadhanaActivity::getId, SadhanaActivity::getValueType));
    }

    private String serializeSnapshot(SadhanaEntry entry) {
        String acts = entry.getActivities().stream()
                .map(a -> a.getActivityCode() + "=" + a.getRawValue())
                .collect(Collectors.joining(", "));
        return "score=" + mapper.roundTwoDecimals(entry.getCalculatedScore()) + "; " + acts;
    }
}
