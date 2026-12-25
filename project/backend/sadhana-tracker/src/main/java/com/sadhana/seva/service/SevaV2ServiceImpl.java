package com.sadhana.seva.service;

import com.sadhana.common.dto.DecisionRequest;
import com.sadhana.common.dto.DecisionType;
import com.sadhana.common.exception.BadRequestException;
import com.sadhana.common.exception.BusinessConflictException;
import com.sadhana.common.exception.ForbiddenOperationException;
import com.sadhana.common.exception.ResourceNotFoundException;
import com.sadhana.common.util.IstTimeUtil;
import com.sadhana.notification.service.NotificationService;
import com.sadhana.security.AuthenticatedUser;
import com.sadhana.seva.dto.ReplacementCandidateResponse;
import com.sadhana.seva.dto.ReplacementRequestCreate;
import com.sadhana.seva.dto.SevaAssignmentResponse;
import com.sadhana.seva.dto.SevaAvailabilityItemResponse;
import com.sadhana.seva.dto.SevaBookingRequest;
import com.sadhana.seva.dto.SevaMapper;
import com.sadhana.seva.dto.SevaReplacementResponse;
import com.sadhana.seva.dto.SevaWeekStatusResponse;
import com.sadhana.seva.dto.WeeklySevaProgressResponse;
import com.sadhana.seva.entity.SevaAssignment;
import com.sadhana.seva.entity.SevaAssignmentStatus;
import com.sadhana.seva.entity.SevaAuditHistory;
import com.sadhana.seva.entity.SevaCatalogueItem;
import com.sadhana.seva.entity.SevaReplacementRequest;
import com.sadhana.seva.entity.SevaReplacementStatus;
import com.sadhana.seva.repository.SevaAssignmentRepository;
import com.sadhana.seva.repository.SevaAuditHistoryRepository;
import com.sadhana.seva.repository.SevaCatalogueRepository;
import com.sadhana.seva.repository.SevaReplacementRequestRepository;
import com.sadhana.user.entity.AccountStatus;
import com.sadhana.user.entity.ResidenceStatus;
import com.sadhana.user.entity.User;
import com.sadhana.user.entity.UserBreakPeriod;
import com.sadhana.user.entity.UserRole;
import com.sadhana.user.repository.UserBreakPeriodRepository;
import com.sadhana.user.repository.UserRepository;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;

@Service
public class SevaV2ServiceImpl implements SevaV2Service {

    private static final Set<SevaAssignmentStatus> COUNTED_PROGRESS_STATUSES = Set.of(
            SevaAssignmentStatus.AWAITING_VERIFICATION,
            SevaAssignmentStatus.VERIFIED,
            SevaAssignmentStatus.LATE_AWAITING_VERIFICATION,
            SevaAssignmentStatus.LATE_VERIFIED
    );

    private final SevaCatalogueRepository catalogueRepository;
    private final SevaAssignmentRepository assignmentRepository;
    private final SevaReplacementRequestRepository replacementRepository;
    private final SevaAuditHistoryRepository auditRepository;
    private final UserRepository userRepository;
    private final UserBreakPeriodRepository breakPeriodRepository;
    private final NotificationService notificationService;
    private final SevaMapper sevaMapper;

    public SevaV2ServiceImpl(
            SevaCatalogueRepository catalogueRepository,
            SevaAssignmentRepository assignmentRepository,
            SevaReplacementRequestRepository replacementRepository,
            SevaAuditHistoryRepository auditRepository,
            UserRepository userRepository,
            UserBreakPeriodRepository breakPeriodRepository,
            NotificationService notificationService,
            SevaMapper sevaMapper
    ) {
        this.catalogueRepository = catalogueRepository;
        this.assignmentRepository = assignmentRepository;
        this.replacementRepository = replacementRepository;
        this.auditRepository = auditRepository;
        this.userRepository = userRepository;
        this.breakPeriodRepository = breakPeriodRepository;
        this.notificationService = notificationService;
        this.sevaMapper = sevaMapper;
    }

    @Override
    @Transactional(readOnly = true)
    public SevaWeekStatusResponse getWeekStatus(LocalDate weekStartDate) {
        LocalDate monday = IstTimeUtil.weekStartMonday(weekStartDate);
        LocalDate sunday = IstTimeUtil.weekEndSunday(monday);
        Instant opensAtUtc = IstTimeUtil.sevaWeekOpenAtUtc(monday);
        boolean open = !Instant.now().isBefore(opensAtUtc);
        return new SevaWeekStatusResponse(monday, sunday, open, opensAtUtc);
    }

    @Override
    @Transactional(readOnly = true)
    public List<SevaAvailabilityItemResponse> getAvailability(AuthenticatedUser actor, LocalDate date) {
        LocalDate targetDate = date != null ? date : IstTimeUtil.todayIst();
        LocalDate weekStart = IstTimeUtil.weekStartMonday(targetDate);
        LocalDate weekEnd = IstTimeUtil.weekEndSunday(weekStart);

        List<SevaCatalogueItem> items = catalogueRepository
                .findByCentreIdAndActiveTrueOrderByNameAsc(actor.centreId(), Pageable.unpaged())
                .getContent()
                .stream()
                .filter(i -> !i.isCustom() || targetDate.equals(i.getCustomDate()))
                .toList();

        List<SevaAssignment> dayAssignments = assignmentRepository
                .findByCentreIdAndAssignmentDateAndStatusNot(actor.centreId(), targetDate, SevaAssignmentStatus.RELEASED);
        List<SevaAssignment> weekAssignments = assignmentRepository
                .findByCentreIdAndAssignmentDateBetweenAndStatusNot(
                        actor.centreId(), weekStart, weekEnd, SevaAssignmentStatus.RELEASED);

        Map<UUID, Long> dayCountBySeva = dayAssignments.stream()
                .collect(Collectors.groupingBy(SevaAssignment::getSevaId, Collectors.counting()));
        Set<UUID> myDaySevas = dayAssignments.stream()
                .filter(a -> a.getDevoteeId().equals(actor.userId()))
                .map(SevaAssignment::getSevaId)
                .collect(Collectors.toSet());
        Map<UUID, Long> weekDaysBySeva = weekAssignments.stream()
                .collect(Collectors.groupingBy(
                        SevaAssignment::getSevaId,
                        Collectors.mapping(SevaAssignment::getAssignmentDate,
                                Collectors.collectingAndThen(Collectors.toSet(), Set::size))
                ))
                .entrySet().stream()
                .collect(Collectors.toMap(Map.Entry::getKey, e -> e.getValue().longValue()));

        return items.stream().map(item -> {
            int booked = dayCountBySeva.getOrDefault(item.getId(), 0L).intValue();
            int remaining = Math.max(0, item.getCapacityPerDay() - booked);
            boolean bookedByMe = myDaySevas.contains(item.getId());
            boolean freqReached = item.getMaxDaysPerWeek() != null
                    && weekDaysBySeva.getOrDefault(item.getId(), 0L) >= item.getMaxDaysPerWeek()
                    && booked == 0;
            boolean available = remaining > 0 && !bookedByMe && !freqReached;
            return new SevaAvailabilityItemResponse(
                    item.getId(),
                    item.getName(),
                    item.getDescription(),
                    item.getCapacityPerDay(),
                    booked,
                    remaining,
                    available,
                    bookedByMe,
                    freqReached,
                    item.isCustom()
            );
        }).toList();
    }

    @Override
    @Transactional
    public SevaAssignmentResponse bookSeva(AuthenticatedUser actor, SevaBookingRequest request) {
        User devotee = loadUser(actor.userId());
        if (devotee.getResidenceStatus() != ResidenceStatus.ACTIVE_RESIDENT) {
            throw new ForbiddenOperationException(
                    "RESIDENT_ONLY", "Only active residents can book Seva.");
        }
        if (devotee.isActiveIm()) {
            throw new BusinessConflictException("IM_EXEMPT", "Active IMs are exempt from booking Seva.");
        }
        if (devotee.isOnBreak()) {
            throw new BusinessConflictException("USER_ON_BREAK", "Turn off On Break before booking a Seva.");
        }
        LocalDate todayIst = IstTimeUtil.todayIst();
        if (request.sevaDate().isBefore(todayIst)) {
            throw new BadRequestException("PAST_DATE_NOT_ALLOWED", "Cannot book Seva for a past date.");
        }
        LocalDate weekStart = IstTimeUtil.weekStartMonday(request.sevaDate());
        if (Instant.now().isBefore(IstTimeUtil.sevaWeekOpenAtUtc(weekStart))) {
            throw new BusinessConflictException(
                    "WEEK_NOT_OPEN", "Booking for this Seva week opens on Saturday at 00:00 IST.");
        }

        SevaCatalogueItem seva = catalogueRepository
                .findByIdAndCentreIdAndActiveTrue(request.sevaId(), devotee.getCentre().getId())
                .orElseThrow(() -> new ResourceNotFoundException("SevaCatalogueItem", request.sevaId()));

        if (seva.isCustom() && !request.sevaDate().equals(seva.getCustomDate())) {
            throw new BadRequestException("CUSTOM_SEVA_DATE_MISMATCH", "Custom Seva is only available on its configured date.");
        }
        if (assignmentRepository.existsByDevoteeIdAndSevaIdAndAssignmentDateAndStatusNot(
                devotee.getId(), seva.getId(), request.sevaDate(), SevaAssignmentStatus.RELEASED)) {
            throw new BusinessConflictException("ALREADY_BOOKED", "You have already booked this Seva for this date.");
        }

        long currentBooked = assignmentRepository.countBySevaIdAndAssignmentDateAndStatusNot(
                seva.getId(), request.sevaDate(), SevaAssignmentStatus.RELEASED);
        if (currentBooked >= seva.getCapacityPerDay()) {
            throw new BusinessConflictException("SEVA_SLOT_FULL", "This Seva has reached capacity for the selected date.");
        }

        if (seva.getMaxDaysPerWeek() != null && currentBooked == 0) {
            LocalDate weekEnd = IstTimeUtil.weekEndSunday(weekStart);
            long distinctDaysBooked = assignmentRepository
                    .findByCentreIdAndAssignmentDateBetweenAndStatusNot(
                            devotee.getCentre().getId(), weekStart, weekEnd, SevaAssignmentStatus.RELEASED)
                    .stream()
                    .filter(a -> a.getSevaId().equals(seva.getId()))
                    .map(SevaAssignment::getAssignmentDate)
                    .distinct()
                    .count();
            if (distinctDaysBooked >= seva.getMaxDaysPerWeek()) {
                throw new BusinessConflictException(
                        "CENTRE_FREQUENCY_LIMIT_REACHED",
                        seva.getName() + " has reached its centre weekly limit of " + seva.getMaxDaysPerWeek() + " days.");
            }
        }

        SevaAssignment assignment = new SevaAssignment();
        assignment.setCentreId(devotee.getCentre().getId());
        assignment.setDevoteeId(devotee.getId());
        assignment.setDevoteeName(devotee.getFullName());
        assignment.setSevaId(seva.getId());
        assignment.setSevaName(seva.getName());
        assignment.setAssignmentDate(request.sevaDate());
        assignment.setStatus(SevaAssignmentStatus.ASSIGNED);

        SevaAssignment saved = assignmentRepository.save(assignment);
        auditRepository.save(new SevaAuditHistory(
                "SEVA_ASSIGNMENT", saved.getId(), "BOOKED",
                devotee.getId(), devotee.getFullName(), null, saved.getSevaName(), null));
        return sevaMapper.toAssignmentResponse(saved);
    }

    @Override
    @Transactional(readOnly = true)
    public WeeklySevaProgressResponse getMyWeeklyProgress(AuthenticatedUser actor, LocalDate weekStartDate) {
        User devotee = loadUser(actor.userId());
        LocalDate monday = IstTimeUtil.weekStartMonday(weekStartDate != null ? weekStartDate : IstTimeUtil.todayIst());
        LocalDate sunday = IstTimeUtil.weekEndSunday(monday);

        int minimumRequired = devotee.getGroup() != null ? devotee.getGroup().getDefaultWeeklySevaRequirement() : 3;
        int breakDays = computeBreakDaysInWeek(devotee.getId(), monday, sunday);
        boolean skipped = breakDays >= 4;

        int completedOrReported = (int) assignmentRepository
                .findByDevoteeIdAndAssignmentDateBetweenAndStatusNot(
                        devotee.getId(), monday, sunday, SevaAssignmentStatus.RELEASED)
                .stream()
                .filter(a -> COUNTED_PROGRESS_STATUSES.contains(a.getStatus()))
                .count();

        int remaining = skipped ? 0 : Math.max(0, minimumRequired - completedOrReported);
        return new WeeklySevaProgressResponse(
                monday, sunday, minimumRequired, completedOrReported, breakDays, skipped, remaining);
    }

    @Override
    @Transactional(readOnly = true)
    public List<ReplacementCandidateResponse> getReplacementCandidates(AuthenticatedUser actor, UUID assignmentId) {
        SevaAssignment assignment = loadOwnedAssignment(actor.userId(), assignmentId);
        List<User> residents = userRepository.findByCentreIdAndRoleAndAccountStatusAndResidenceStatus(
                assignment.getCentreId(), UserRole.DEVOTEE, AccountStatus.ACTIVE, ResidenceStatus.ACTIVE_RESIDENT);

        Set<UUID> bookedOnSame = assignmentRepository
                .findByCentreIdAndAssignmentDateAndStatusNot(
                        assignment.getCentreId(), assignment.getAssignmentDate(), SevaAssignmentStatus.RELEASED)
                .stream()
                .filter(a -> a.getSevaId().equals(assignment.getSevaId()))
                .map(SevaAssignment::getDevoteeId)
                .collect(Collectors.toSet());

        return residents.stream()
                .filter(u -> !u.getId().equals(actor.userId()))
                .filter(u -> !u.isActiveIm())
                .filter(u -> !u.isOnBreak())
                .filter(u -> !bookedOnSame.contains(u.getId()))
                .map(u -> new ReplacementCandidateResponse(
                        u.getId(),
                        u.getUniqueId(),
                        u.getFullName(),
                        u.getGroup() != null ? u.getGroup().getName() : null))
                .toList();
    }

    @Override
    @Transactional
    public SevaReplacementResponse createReplacementRequest(
            AuthenticatedUser actor, UUID assignmentId, ReplacementRequestCreate request) {
        SevaAssignment assignment = loadOwnedAssignment(actor.userId(), assignmentId);
        if (assignment.getStatus() != SevaAssignmentStatus.ASSIGNED) {
            throw new BusinessConflictException(
                    "INVALID_ASSIGNMENT_STATE", "Only ASSIGNED Sevas can be replaced.");
        }
        if (replacementRepository.existsByAssignmentIdAndStatus(assignmentId, SevaReplacementStatus.PENDING)) {
            throw new BusinessConflictException(
                    "PENDING_REPLACEMENT_EXISTS", "A pending replacement request already exists for this Seva.");
        }

        User target = loadUser(request.targetUserId());
        if (!target.getCentre().getId().equals(assignment.getCentreId())
                || target.getAccountStatus() != AccountStatus.ACTIVE
                || target.getResidenceStatus() != ResidenceStatus.ACTIVE_RESIDENT
                || target.isOnBreak()
                || target.isActiveIm()) {
            throw new BadRequestException("INVALID_REPLACEMENT_CANDIDATE", "Selected devotee is not eligible for replacement.");
        }
        if (assignmentRepository.existsByDevoteeIdAndSevaIdAndAssignmentDateAndStatusNot(
                target.getId(), assignment.getSevaId(), assignment.getAssignmentDate(), SevaAssignmentStatus.RELEASED)) {
            throw new BusinessConflictException("ALREADY_BOOKED", "Target devotee already has this Seva on that date.");
        }

        SevaReplacementRequest entity = new SevaReplacementRequest();
        entity.setCentreId(assignment.getCentreId());
        entity.setAssignmentId(assignmentId);
        entity.setRequesterId(actor.userId());
        entity.setTargetUserId(target.getId());
        entity.setStatus(SevaReplacementStatus.PENDING);
        entity.setReason(request.reason() != null ? request.reason().trim() : null);

        SevaReplacementRequest saved = replacementRepository.save(entity);
        User requester = loadUser(actor.userId());
        notificationService.notifyUser(
                target.getId(),
                "Seva Replacement Request",
                requester.getFullName() + " requested you to take " + assignment.getSevaName()
                        + " on " + assignment.getAssignmentDate() + ".",
                "SEVA_REPLACEMENT_REQUEST",
                true);

        return toReplacementResponse(saved, assignment, requester, target);
    }

    @Override
    @Transactional(readOnly = true)
    public Page<SevaReplacementResponse> listIncomingReplacements(AuthenticatedUser actor, Pageable pageable) {
        return replacementRepository.findByTargetUserIdOrderByCreatedAtDesc(actor.userId(), pageable)
                .map(this::mapReplacement);
    }

    @Override
    @Transactional(readOnly = true)
    public Page<SevaReplacementResponse> listOutgoingReplacements(AuthenticatedUser actor, Pageable pageable) {
        return replacementRepository.findByRequesterIdOrderByCreatedAtDesc(actor.userId(), pageable)
                .map(this::mapReplacement);
    }

    @Override
    @Transactional
    public SevaReplacementResponse decideReplacementRequest(
            AuthenticatedUser actor, UUID replacementId, DecisionRequest decision) {
        SevaReplacementRequest req = replacementRepository.findById(replacementId)
                .orElseThrow(() -> new ResourceNotFoundException("SevaReplacementRequest", replacementId));
        if (!req.getTargetUserId().equals(actor.userId())) {
            throw new ForbiddenOperationException("FORBIDDEN", "Only the target devotee can decide this request.");
        }
        if (req.getStatus() != SevaReplacementStatus.PENDING) {
            throw new BusinessConflictException("REQUEST_ALREADY_DECIDED", "Replacement request is already resolved.");
        }

        SevaAssignment assignment = assignmentRepository.findById(req.getAssignmentId())
                .orElseThrow(() -> new ResourceNotFoundException("SevaAssignment", req.getAssignmentId()));
        User target = loadUser(req.getTargetUserId());
        User requester = loadUser(req.getRequesterId());
        req.setReviewedAt(Instant.now());

        if (decision.decision() == DecisionType.APPROVE) {
            if (target.getAccountStatus() != AccountStatus.ACTIVE
                    || target.getResidenceStatus() != ResidenceStatus.ACTIVE_RESIDENT
                    || target.isOnBreak()
                    || target.isActiveIm()) {
                throw new BusinessConflictException(
                        "TARGET_NO_LONGER_ELIGIBLE", "You are no longer eligible to accept this Seva replacement.");
            }
            if (assignmentRepository.existsByDevoteeIdAndSevaIdAndAssignmentDateAndStatusNot(
                    target.getId(), assignment.getSevaId(), assignment.getAssignmentDate(), SevaAssignmentStatus.RELEASED)) {
                throw new BusinessConflictException(
                        "ALREADY_BOOKED", "You already hold this Seva on " + assignment.getAssignmentDate() + ".");
            }
            req.setStatus(SevaReplacementStatus.APPROVED);
            assignment.setDevoteeId(target.getId());
            assignment.setDevoteeName(target.getFullName());
            assignmentRepository.save(assignment);

            List<SevaReplacementRequest> others = replacementRepository
                    .findByAssignmentIdAndStatus(assignment.getId(), SevaReplacementStatus.PENDING);
            for (SevaReplacementRequest other : others) {
                if (!other.getId().equals(req.getId())) {
                    other.setStatus(SevaReplacementStatus.CANCELLED);
                }
            }
            replacementRepository.saveAll(others);

            auditRepository.save(new SevaAuditHistory(
                    "SEVA_ASSIGNMENT", assignment.getId(), "REPLACED",
                    target.getId(), target.getFullName(),
                    requester.getFullName(), target.getFullName(), req.getReason()));
        } else {
            req.setStatus(SevaReplacementStatus.REJECTED);
            req.setDecisionReason(decision.reason() != null ? decision.reason().trim() : null);
        }

        SevaReplacementRequest saved = replacementRepository.save(req);
        return toReplacementResponse(saved, assignment, requester, target);
    }

    @Override
    @Transactional
    public SevaReplacementResponse cancelReplacementRequest(AuthenticatedUser actor, UUID replacementId) {
        SevaReplacementRequest req = replacementRepository.findById(replacementId)
                .orElseThrow(() -> new ResourceNotFoundException("SevaReplacementRequest", replacementId));
        if (!req.getRequesterId().equals(actor.userId())) {
            throw new ForbiddenOperationException("FORBIDDEN", "Only the requester can cancel this request.");
        }
        if (req.getStatus() != SevaReplacementStatus.PENDING) {
            throw new BusinessConflictException("REQUEST_NOT_PENDING", "Only pending replacement requests can be cancelled.");
        }
        req.setStatus(SevaReplacementStatus.CANCELLED);
        SevaReplacementRequest saved = replacementRepository.save(req);
        return mapReplacement(saved);
    }

    private int computeBreakDaysInWeek(UUID userId, LocalDate monday, LocalDate sunday) {
        LocalDate todayIst = IstTimeUtil.todayIst();
        List<UserBreakPeriod> periods = breakPeriodRepository.findByUserId(userId);
        int total = 0;
        for (UserBreakPeriod p : periods) {
            LocalDate start = p.getStartDateIst().isAfter(monday) ? p.getStartDateIst() : monday;
            LocalDate rawEnd = p.getEndDateIst() != null ? p.getEndDateIst() : todayIst;
            LocalDate end = rawEnd.isBefore(sunday) ? rawEnd : sunday;
            if (!end.isBefore(start)) {
                total += (int) ChronoUnit.DAYS.between(start, end) + 1;
            }
        }
        return Math.min(7, total);
    }

    private SevaAssignment loadOwnedAssignment(UUID userId, UUID assignmentId) {
        SevaAssignment assignment = assignmentRepository.findById(assignmentId)
                .orElseThrow(() -> new ResourceNotFoundException("SevaAssignment", assignmentId));
        if (!assignment.getDevoteeId().equals(userId)) {
            throw new ForbiddenOperationException("FORBIDDEN", "You can only manage your own Seva assignments.");
        }
        return assignment;
    }

    private User loadUser(UUID userId) {
        return userRepository.findWithDetailsById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User", userId));
    }

    private SevaReplacementResponse mapReplacement(SevaReplacementRequest req) {
        SevaAssignment assignment = assignmentRepository.findById(req.getAssignmentId()).orElse(null);
        User requester = userRepository.findById(req.getRequesterId()).orElse(null);
        User target = userRepository.findById(req.getTargetUserId()).orElse(null);
        return toReplacementResponse(req, assignment, requester, target);
    }

    private SevaReplacementResponse toReplacementResponse(
            SevaReplacementRequest req, SevaAssignment a, User requester, User target) {
        return new SevaReplacementResponse(
                req.getId(),
                req.getAssignmentId(),
                a != null ? a.getSevaId() : null,
                a != null ? a.getSevaName() : null,
                a != null ? a.getAssignmentDate() : null,
                req.getRequesterId(),
                requester != null ? requester.getFullName() : null,
                req.getTargetUserId(),
                target != null ? target.getFullName() : null,
                req.getStatus().name(),
                req.getReason(),
                req.getDecisionReason(),
                req.getReviewedAt(),
                req.getCreatedAt()
        );
    }
}
