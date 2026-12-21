package com.sadhana.sadhana.service;

import com.sadhana.common.exception.BadRequestException;
import com.sadhana.common.exception.BusinessConflictException;
import com.sadhana.common.exception.ForbiddenOperationException;
import com.sadhana.common.exception.ResourceNotFoundException;
import com.sadhana.common.util.IstTimeUtil;
import com.sadhana.sadhana.dto.SadhanaActivityDefinitionResponse;
import com.sadhana.sadhana.dto.SadhanaActivityInput;
import com.sadhana.sadhana.dto.SadhanaEntryCorrectRequest;
import com.sadhana.sadhana.dto.SadhanaEntryCreateRequest;
import com.sadhana.sadhana.dto.SadhanaEntryResponse;
import com.sadhana.sadhana.dto.SadhanaMapper;
import com.sadhana.sadhana.dto.SadhanaScoreSummaryResponse;
import com.sadhana.sadhana.dto.SadhanaWeekResponse;
import com.sadhana.sadhana.entity.ActivityValueType;
import com.sadhana.sadhana.entity.SadhanaActivity;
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
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;

@Service
public class SadhanaServiceImpl implements SadhanaService {

    private final SadhanaActivityRepository activityRepository;
    private final SadhanaEntryRepository entryRepository;
    private final SadhanaEntryAuditRepository auditRepository;
    private final UserRepository userRepository;
    private final SadhanaScoringEngine scoringEngine;
    private final SadhanaMapper mapper;

    public SadhanaServiceImpl(
            SadhanaActivityRepository activityRepository,
            SadhanaEntryRepository entryRepository,
            SadhanaEntryAuditRepository auditRepository,
            UserRepository userRepository,
            SadhanaScoringEngine scoringEngine,
            SadhanaMapper mapper
    ) {
        this.activityRepository = activityRepository;
        this.entryRepository = entryRepository;
        this.auditRepository = auditRepository;
        this.userRepository = userRepository;
        this.scoringEngine = scoringEngine;
        this.mapper = mapper;
    }

    @Override
    @Transactional(readOnly = true)
    public List<SadhanaActivityDefinitionResponse> listActivities() {
        return activityRepository.findByActiveTrueOrderByDisplayOrderAsc().stream()
                .map(mapper::toDefinitionResponse)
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
        boolean weekAlreadyLocked = IstTimeUtil.isWeekLocked(request.entryDate(), now);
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
        entry.setLocked(weekAlreadyLocked);
        entry.setLockedAt(weekAlreadyLocked ? IstTimeUtil.weeklyLockDeadlineUtc(entry.getWeekStartDate()) : null);

        List<SadhanaEntryActivity> scoredActivities = scoreActivities(groupCode, request.activities(), activityMap);
        entry.replaceActivities(scoredActivities);
        double totalScore = cardMarks + scoredActivities.stream()
                .mapToDouble(SadhanaEntryActivity::getCalculatedMarks)
                .sum();
        entry.setCalculatedScore(totalScore);

        SadhanaEntry saved = entryRepository.save(entry);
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

        double currentWeekScore = entryRepository.findWeekEntriesWithActivities(userId, currentWeekStart)
                .stream()
                .mapToDouble(SadhanaEntry::getCalculatedScore)
                .sum();

        LocalDate monthStart = todayIst.withDayOfMonth(1);
        LocalDate monthEnd = todayIst.withDayOfMonth(todayIst.lengthOfMonth());
        List<SadhanaEntry> lockedMonthEntries = entryRepository
                .findByUserIdAndLockedTrueAndEntryDateBetween(userId, monthStart, monthEnd);

        Map<LocalDate, Double> weeklyTotals = lockedMonthEntries.stream()
                .collect(Collectors.groupingBy(
                        SadhanaEntry::getWeekStartDate,
                        Collectors.summingDouble(SadhanaEntry::getCalculatedScore)));

        double monthlyAverage = weeklyTotals.isEmpty()
                ? 0.0
                : weeklyTotals.values().stream().mapToDouble(Double::doubleValue).average().orElse(0.0);

        return new SadhanaScoreSummaryResponse(
                mapper.roundTwoDecimals(currentWeekScore),
                mapper.roundTwoDecimals(monthlyAverage)
        );
    }

    private List<SadhanaEntryActivity> scoreActivities(
            String groupCode,
            List<SadhanaActivityInput> inputs,
            Map<UUID, SadhanaActivity> activityMap
    ) {
        List<SadhanaEntryActivity> result = new ArrayList<>();
        for (SadhanaActivityInput input : inputs) {
            SadhanaActivity def = activityMap.get(input.activityId());
            if (def == null) {
                throw new ResourceNotFoundException("SadhanaActivity", input.activityId());
            }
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
