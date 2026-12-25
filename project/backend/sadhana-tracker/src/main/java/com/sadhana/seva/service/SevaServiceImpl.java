package com.sadhana.seva.service;

import com.sadhana.common.exception.BadRequestException;
import com.sadhana.common.exception.BusinessConflictException;
import com.sadhana.common.exception.ForbiddenOperationException;
import com.sadhana.common.exception.ResourceNotFoundException;
import com.sadhana.common.util.IstTimeUtil;
import com.sadhana.notification.service.NotificationService;
import com.sadhana.security.AuthenticatedUser;
import com.sadhana.seva.dto.SevaAssignmentChangeCreateRequest;
import com.sadhana.seva.dto.SevaAssignmentResponse;
import com.sadhana.seva.dto.SevaCatalogueItemResponse;
import com.sadhana.seva.dto.SevaChangeRequestResponse;
import com.sadhana.seva.dto.SevaCompletionReportRequest;
import com.sadhana.seva.dto.SevaCompletionResponse;
import com.sadhana.seva.dto.SevaMapper;
import com.sadhana.seva.dto.SevaRequestCreate;
import com.sadhana.seva.dto.SevaRequestResponse;
import com.sadhana.seva.dto.SevaRequestUpdate;
import com.sadhana.seva.dto.SevaSlotResponse;
import com.sadhana.seva.dto.WeeklySevaRosterResponse;
import com.sadhana.seva.entity.OfferingWindowType;
import com.sadhana.seva.entity.SevaAssignment;
import com.sadhana.seva.entity.SevaAssignmentChangeRequest;
import com.sadhana.seva.entity.SevaAssignmentStatus;
import com.sadhana.seva.entity.SevaAuditHistory;
import com.sadhana.seva.entity.SevaCatalogueItem;
import com.sadhana.seva.entity.SevaChangeRequestStatus;
import com.sadhana.seva.entity.SevaCompletionReport;
import com.sadhana.seva.entity.SevaRequest;
import com.sadhana.seva.entity.SevaRequestStatus;
import com.sadhana.seva.entity.SevaSlot;
import com.sadhana.seva.entity.SevaVerificationStatus;
import com.sadhana.seva.repository.SevaAssignmentChangeRequestRepository;
import com.sadhana.seva.repository.SevaAssignmentRepository;
import com.sadhana.seva.repository.SevaAuditHistoryRepository;
import com.sadhana.seva.repository.SevaCatalogueRepository;
import com.sadhana.seva.repository.SevaCompletionReportRepository;
import com.sadhana.seva.repository.SevaRequestRepository;
import com.sadhana.seva.repository.SevaSlotRepository;
import com.sadhana.user.dto.AuditHistoryItemResponse;
import com.sadhana.user.entity.ResidenceStatus;
import com.sadhana.user.entity.User;
import com.sadhana.user.repository.UserRepository;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalTime;
import java.util.List;
import java.util.UUID;

@Service
public class SevaServiceImpl implements SevaService {

    private final SevaCatalogueRepository catalogueRepository;
    private final SevaSlotRepository slotRepository;
    private final SevaRequestRepository requestRepository;
    private final SevaAssignmentRepository assignmentRepository;
    private final SevaAssignmentChangeRequestRepository changeRequestRepository;
    private final SevaCompletionReportRepository completionRepository;
    private final SevaAuditHistoryRepository auditRepository;
    private final UserRepository userRepository;
    private final NotificationService notificationService;
    private final SevaMapper mapper;

    public SevaServiceImpl(
            SevaCatalogueRepository catalogueRepository,
            SevaSlotRepository slotRepository,
            SevaRequestRepository requestRepository,
            SevaAssignmentRepository assignmentRepository,
            SevaAssignmentChangeRequestRepository changeRequestRepository,
            SevaCompletionReportRepository completionRepository,
            SevaAuditHistoryRepository auditRepository,
            UserRepository userRepository,
            NotificationService notificationService,
            SevaMapper mapper
    ) {
        this.catalogueRepository = catalogueRepository;
        this.slotRepository = slotRepository;
        this.requestRepository = requestRepository;
        this.assignmentRepository = assignmentRepository;
        this.changeRequestRepository = changeRequestRepository;
        this.completionRepository = completionRepository;
        this.auditRepository = auditRepository;
        this.userRepository = userRepository;
        this.notificationService = notificationService;
        this.mapper = mapper;
    }

    @Override
    @Transactional(readOnly = true)
    public Page<SevaCatalogueItemResponse> listCatalogue(UUID centreId, Pageable pageable) {
        return catalogueRepository.findByCentreIdAndActiveTrueOrderByNameAsc(centreId, pageable)
                .map(mapper::toCatalogueResponse);
    }

    @Override
    @Transactional(readOnly = true)
    public Page<SevaSlotResponse> listSlots(UUID centreId, Pageable pageable) {
        return slotRepository.findByCentreIdAndActiveTrueOrderByStartTimeAsc(centreId, pageable)
                .map(s -> mapper.toSlotResponse(s, null));
    }

    @Override
    @Transactional
    public SevaRequestResponse submitRequest(AuthenticatedUser actor, SevaRequestCreate request) {
        User devotee = loadUser(actor.userId());
        ensureEligibleForSeva(devotee);

        SevaCatalogueItem seva = catalogueRepository
                .findByIdAndCentreIdAndActiveTrue(request.sevaId(), devotee.getCentre().getId())
                .orElseThrow(() -> new ResourceNotFoundException("SevaCatalogueItem", request.sevaId()));

        SevaSlot slot = slotRepository.findByIdAndCentreId(request.slotId(), devotee.getCentre().getId())
                .filter(SevaSlot::isActive)
                .orElseThrow(() -> new ResourceNotFoundException("SevaSlot", request.slotId()));

        SevaRequest entity = new SevaRequest();
        entity.setCentreId(devotee.getCentre().getId());
        entity.setDevoteeId(devotee.getId());
        entity.setDevoteeName(devotee.getFullName());
        entity.setSevaId(seva.getId());
        entity.setSevaName(seva.getName());
        entity.setSlotId(slot.getId());
        entity.setSlotName(slot.getName());
        entity.setRequestedDate(request.requestedDate());
        entity.setStatus(SevaRequestStatus.PENDING);
        entity.setRemarks(trimToNull(request.remarks()));

        SevaRequest saved = requestRepository.save(entity);
        recordAudit("SEVA_REQUEST", saved.getId(), "CREATED", devotee, null, "PENDING", null);
        return mapper.toRequestResponse(saved);
    }

    @Override
    @Transactional(readOnly = true)
    public Page<SevaRequestResponse> listMyRequests(UUID devoteeId, Pageable pageable) {
        return requestRepository.findByDevoteeIdOrderByCreatedAtDesc(devoteeId, pageable)
                .map(mapper::toRequestResponse);
    }

    @Override
    @Transactional
    public SevaRequestResponse updateMyRequest(
            AuthenticatedUser actor, UUID requestId, SevaRequestUpdate update) {
        SevaRequest req = requestRepository.findById(requestId)
                .orElseThrow(() -> new ResourceNotFoundException("SevaRequest", requestId));

        if (!req.getDevoteeId().equals(actor.userId())) {
            throw new ForbiddenOperationException("FORBIDDEN", "You can only edit your own Seva requests.");
        }
        if (req.getStatus() != SevaRequestStatus.PENDING) {
            throw new BusinessConflictException(
                    "REQUEST_NOT_PENDING", "Only pending Seva requests can be edited.");
        }

        User devotee = loadUser(actor.userId());
        String prevSummary = req.getSevaName() + " @ " + req.getSlotName() + " (" + req.getRequestedDate() + ")";

        if (update.sevaId() != null) {
            SevaCatalogueItem seva = catalogueRepository
                    .findByIdAndCentreIdAndActiveTrue(update.sevaId(), req.getCentreId())
                    .orElseThrow(() -> new ResourceNotFoundException("SevaCatalogueItem", update.sevaId()));
            req.setSevaId(seva.getId());
            req.setSevaName(seva.getName());
        }
        if (update.slotId() != null) {
            SevaSlot slot = slotRepository.findByIdAndCentreId(update.slotId(), req.getCentreId())
                    .filter(SevaSlot::isActive)
                    .orElseThrow(() -> new ResourceNotFoundException("SevaSlot", update.slotId()));
            req.setSlotId(slot.getId());
            req.setSlotName(slot.getName());
        }
        if (update.requestedDate() != null) {
            req.setRequestedDate(update.requestedDate());
        }
        if (update.remarks() != null) {
            req.setRemarks(trimToNull(update.remarks()));
        }

        SevaRequest saved = requestRepository.save(req);
        String newSummary = saved.getSevaName() + " @ " + saved.getSlotName() + " (" + saved.getRequestedDate() + ")";
        recordAudit("SEVA_REQUEST", saved.getId(), "EDITED", devotee, prevSummary, newSummary, null);

        return mapper.toRequestResponse(saved);
    }

    @Override
    @Transactional
    public void withdrawMyRequest(AuthenticatedUser actor, UUID requestId) {
        SevaRequest req = requestRepository.findById(requestId)
                .orElseThrow(() -> new ResourceNotFoundException("SevaRequest", requestId));

        if (!req.getDevoteeId().equals(actor.userId())) {
            throw new ForbiddenOperationException("FORBIDDEN", "You can only withdraw your own Seva requests.");
        }
        if (req.getStatus() != SevaRequestStatus.PENDING) {
            throw new BusinessConflictException(
                    "REQUEST_NOT_PENDING", "Only pending Seva requests can be withdrawn.");
        }

        User devotee = loadUser(actor.userId());
        req.setStatus(SevaRequestStatus.WITHDRAWN);
        requestRepository.save(req);
        recordAudit("SEVA_REQUEST", req.getId(), "WITHDRAWN", devotee, "PENDING", "WITHDRAWN", null);
    }

    @Override
    @Transactional(readOnly = true)
    public List<AuditHistoryItemResponse> getRequestHistory(AuthenticatedUser actor, UUID requestId) {
        SevaRequest req = requestRepository.findById(requestId)
                .orElseThrow(() -> new ResourceNotFoundException("SevaRequest", requestId));

        boolean isOwner = req.getDevoteeId().equals(actor.userId());
        boolean isCentreIm = actor.activeIm() && req.getCentreId().equals(actor.centreId());
        if (!isOwner && !isCentreIm) {
            throw new ForbiddenOperationException("FORBIDDEN", "You do not have permission to view this history.");
        }

        return auditRepository.findByEntityTypeAndEntityIdOrderByCreatedAtDesc("SEVA_REQUEST", requestId)
                .stream()
                .map(mapper::toAuditResponse)
                .toList();
    }

    @Override
    @Transactional(readOnly = true)
    public WeeklySevaRosterResponse getWeeklyRoster(UUID centreId, LocalDate weekStartDate) {
        LocalDate weekStart = IstTimeUtil.weekStartMonday(
                weekStartDate != null ? weekStartDate : IstTimeUtil.todayIst());
        LocalDate weekEnd = IstTimeUtil.weekEndSunday(weekStart);

        List<SevaAssignmentResponse> assignments = assignmentRepository
                .findWeeklyRoster(centreId, weekStart, weekEnd)
                .stream()
                .map(mapper::toAssignmentResponse)
                .toList();

        return new WeeklySevaRosterResponse(weekStart, weekEnd, assignments);
    }

    @Override
    @Transactional(readOnly = true)
    public Page<SevaAssignmentResponse> listMyAssignments(UUID devoteeId, Pageable pageable) {
        return assignmentRepository.findByDevoteeIdOrderByAssignmentDateDesc(devoteeId, pageable)
                .map(mapper::toAssignmentResponse);
    }

    @Override
    @Transactional(readOnly = true)
    public SevaAssignmentResponse getAssignmentDetails(AuthenticatedUser actor, UUID assignmentId) {
        SevaAssignment assignment = assignmentRepository.findWithSlotById(assignmentId)
                .orElseThrow(() -> new ResourceNotFoundException("SevaAssignment", assignmentId));

        boolean isOwner = assignment.getDevoteeId().equals(actor.userId());
        boolean isSameCentreImOrPreacher = assignment.getCentreId().equals(actor.centreId())
                && (actor.activeIm() || "PREACHER".equals(actor.role()));

        if (!isOwner && !isSameCentreImOrPreacher) {
            throw new ForbiddenOperationException("FORBIDDEN", "You cannot view this Seva assignment.");
        }
        return mapper.toAssignmentResponse(assignment);
    }

    @Override
    @Transactional(readOnly = true)
    public List<AuditHistoryItemResponse> getAssignmentHistory(AuthenticatedUser actor, UUID assignmentId) {
        SevaAssignment assignment = assignmentRepository.findWithSlotById(assignmentId)
                .orElseThrow(() -> new ResourceNotFoundException("SevaAssignment", assignmentId));

        boolean isOwner = assignment.getDevoteeId().equals(actor.userId());
        boolean isCentreIm = actor.activeIm() && assignment.getCentreId().equals(actor.centreId());
        if (!isOwner && !isCentreIm) {
            throw new ForbiddenOperationException("FORBIDDEN", "You cannot view this assignment history.");
        }

        return auditRepository.findByEntityTypeAndEntityIdOrderByCreatedAtDesc("SEVA_ASSIGNMENT", assignmentId)
                .stream()
                .map(mapper::toAuditResponse)
                .toList();
    }

    @Override
    @Transactional
    public SevaChangeRequestResponse requestAssignmentChange(
            AuthenticatedUser actor, UUID assignmentId, SevaAssignmentChangeCreateRequest request) {
        SevaAssignment assignment = assignmentRepository.findWithSlotById(assignmentId)
                .orElseThrow(() -> new ResourceNotFoundException("SevaAssignment", assignmentId));

        if (!assignment.getDevoteeId().equals(actor.userId())) {
            throw new ForbiddenOperationException("FORBIDDEN", "You can only request changes for your own Seva.");
        }
        if (assignment.getStatus() != SevaAssignmentStatus.ASSIGNED) {
            throw new BusinessConflictException(
                    "ASSIGNMENT_NOT_ELIGIBLE", "Only active ASSIGNED Sevas can have change requests.");
        }

        User devotee = loadUser(actor.userId());
        SevaAssignmentChangeRequest cr = new SevaAssignmentChangeRequest();
        cr.setCentreId(assignment.getCentreId());
        cr.setAssignmentId(assignmentId);
        cr.setDevoteeId(devotee.getId());
        cr.setRequestedSlotId(request.requestedSlotId());
        cr.setRequestedDate(request.requestedDate());
        cr.setStatus(SevaChangeRequestStatus.PENDING);
        cr.setReason(request.reason().trim());

        SevaChangeRequestResponse saved = mapper.toChangeResponse(changeRequestRepository.save(cr));
        recordAudit("SEVA_ASSIGNMENT", assignmentId, "CHANGE_REQUESTED", devotee,
                null, "PENDING", cr.getReason());
        return saved;
    }

    @Override
    @Transactional
    public SevaCompletionResponse reportCompletion(
            AuthenticatedUser actor, UUID assignmentId, SevaCompletionReportRequest request) {
        if (!Boolean.TRUE.equals(request.completed())) {
            throw new BadRequestException("COMPLETED_REQUIRED", "completed must be true when reporting completion.");
        }

        SevaAssignment assignment = assignmentRepository.findWithSlotById(assignmentId)
                .orElseThrow(() -> new ResourceNotFoundException("SevaAssignment", assignmentId));

        if (!assignment.getDevoteeId().equals(actor.userId())) {
            throw new ForbiddenOperationException("FORBIDDEN", "You can only report completion for your own Seva.");
        }
        if (assignment.getStatus() == SevaAssignmentStatus.RELEASED
                || assignment.getStatus() == SevaAssignmentStatus.VERIFIED
                || assignment.getStatus() == SevaAssignmentStatus.LATE_VERIFIED) {
            throw new BusinessConflictException(
                    "INVALID_ASSIGNMENT_STATE", "Cannot report completion for assignment in state: " + assignment.getStatus());
        }

        User devotee = loadUser(actor.userId());
        Instant now = Instant.now();
        LocalDate weekSunday = IstTimeUtil.weekEndSunday(
                IstTimeUtil.weekStartMonday(assignment.getAssignmentDate()));
        boolean isLate = IstTimeUtil.todayIst().isAfter(weekSunday);

        SevaCompletionReport report = completionRepository.findByAssignmentId(assignmentId)
                .orElseGet(SevaCompletionReport::new);

        if (report.getId() != null
                && report.getVerificationStatus() != SevaVerificationStatus.REJECTED
                && report.getVerificationStatus() != SevaVerificationStatus.LATE_REJECTED) {
            throw new BusinessConflictException(
                    "COMPLETION_ALREADY_REPORTED", "Completion has already been reported for this assignment.");
        }

        report.setCentreId(assignment.getCentreId());
        report.setAssignmentId(assignmentId);
        report.setDevoteeId(devotee.getId());
        report.setCompleted(true);
        report.setReportedAt(now);
        SevaVerificationStatus nextStatus = isLate
                ? SevaVerificationStatus.LATE_AWAITING_VERIFICATION
                : SevaVerificationStatus.AWAITING_VERIFICATION;
        report.setVerificationStatus(nextStatus);
        report.setRemarks(trimToNull(request.remarks()));
        report.setRejectionReason(null);

        assignment.setStatus(isLate
                ? SevaAssignmentStatus.LATE_AWAITING_VERIFICATION
                : SevaAssignmentStatus.AWAITING_VERIFICATION);
        if (!assignment.isOfferingAlertSent()) {
            boolean sent = triggerOfferingNotificationIfEligible(assignment, devotee, now);
            if (sent) {
                assignment.setOfferingAlertSent(true);
            }
        }
        assignmentRepository.save(assignment);
        SevaCompletionReport saved = completionRepository.save(report);

        recordAudit("SEVA_ASSIGNMENT", assignmentId, "COMPLETION_REPORTED", devotee,
                null, saved.getVerificationStatus().name(), saved.getRemarks());

        return mapper.toCompletionResponse(saved);
    }

    @Override
    @Transactional(readOnly = true)
    public Page<SevaCompletionResponse> listMyCompletions(UUID devoteeId, Pageable pageable) {
        return completionRepository.findByDevoteeIdOrderByReportedAtDesc(devoteeId, pageable)
                .map(mapper::toCompletionResponse);
    }

    private boolean triggerOfferingNotificationIfEligible(
            SevaAssignment assignment, User devotee, Instant reportedAt) {
        SevaCatalogueItem seva = catalogueRepository.findById(assignment.getSevaId()).orElse(null);
        if (seva == null || seva.getOfferingWindowType() == OfferingWindowType.NONE) {
            return false;
        }

        LocalTime istTime = reportedAt.atZone(IstTimeUtil.IST_ZONE).toLocalTime();
        boolean inWindow = switch (seva.getOfferingWindowType()) {
            case MORNING_OFFERING -> !istTime.isBefore(LocalTime.of(5, 0)) && !istTime.isAfter(LocalTime.of(10, 0));
            case NOON_OFFERING -> !istTime.isBefore(LocalTime.of(11, 0)) && !istTime.isAfter(LocalTime.of(15, 0));
            case EVENING_OFFERING -> !istTime.isBefore(LocalTime.of(17, 0)) && !istTime.isAfter(LocalTime.of(21, 0));
            case NONE -> false;
        };

        if (inWindow) {
            notificationService.notifyActiveCentreResidents(
                    assignment.getCentreId(),
                    seva.getName() + " Completed",
                    devotee.getFullName() + " has completed " + seva.getName() + ".",
                    "SEVA_COMPLETION",
                    false
            );
            return true;
        }
        return false;
    }

    private void ensureEligibleForSeva(User user) {
        if (user.isActiveIm()) {
            throw new ForbiddenOperationException(
                    "IM_EXEMPT_FROM_SEVA", "Active IMs do not perform Seva and cannot submit Seva requests.");
        }
        if (user.getResidenceStatus() == ResidenceStatus.TEMPORARILY_INACTIVE) {
            throw new ForbiddenOperationException(
                    "TEMPORARILY_INACTIVE", "Temporarily inactive devotees are excluded from Seva requests.");
        }
    }

    private User loadUser(UUID userId) {
        return userRepository.findWithDetailsById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User", userId));
    }

    private void recordAudit(
            String entityType,
            UUID entityId,
            String action,
            User actor,
            String prevValue,
            String newValue,
            String reason
    ) {
        auditRepository.save(new SevaAuditHistory(
                entityType,
                entityId,
                action,
                actor.getId(),
                actor.getFullName(),
                prevValue,
                newValue,
                reason
        ));
    }

    private String trimToNull(String value) {
        if (value == null) return null;
        String trimmed = value.trim();
        return trimmed.isEmpty() ? null : trimmed;
    }
}
