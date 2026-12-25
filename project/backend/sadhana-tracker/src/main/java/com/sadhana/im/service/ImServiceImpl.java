package com.sadhana.im.service;

import com.sadhana.common.dto.DecisionRequest;
import com.sadhana.common.dto.DecisionType;
import com.sadhana.common.exception.BadRequestException;
import com.sadhana.common.exception.BusinessConflictException;
import com.sadhana.common.exception.ForbiddenOperationException;
import com.sadhana.common.exception.ResourceNotFoundException;
import com.sadhana.common.util.IstTimeUtil;
import com.sadhana.im.dto.ImAppointmentCreateRequest;
import com.sadhana.im.dto.ImAppointmentResponse;
import com.sadhana.im.dto.ImAppointmentTerminateRequest;
import com.sadhana.im.dto.ImDashboardResponse;
import com.sadhana.im.dto.SevaAssignmentCreateRequest;
import com.sadhana.im.dto.SevaAssignmentUpdateRequest;
import com.sadhana.im.dto.SevaShortageItemResponse;
import com.sadhana.im.dto.SevaSlotUpdateRequest;
import com.sadhana.im.entity.ImAppointment;
import com.sadhana.im.entity.ImAppointmentStatus;
import com.sadhana.im.repository.ImAppointmentRepository;
import com.sadhana.notification.service.NotificationService;
import com.sadhana.security.AuthenticatedUser;
import com.sadhana.seva.dto.SevaAssignmentResponse;
import com.sadhana.seva.dto.SevaChangeRequestResponse;
import com.sadhana.seva.dto.SevaCompletionResponse;
import com.sadhana.seva.dto.SevaMapper;
import com.sadhana.seva.dto.SevaRequestResponse;
import com.sadhana.seva.dto.SevaSlotResponse;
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
import com.sadhana.user.entity.AccountStatus;
import com.sadhana.user.entity.ResidenceStatus;
import com.sadhana.user.entity.User;
import com.sadhana.user.entity.UserRole;
import com.sadhana.user.repository.UserRepository;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

@Service
public class ImServiceImpl implements ImService {

    private static final List<SevaVerificationStatus> PENDING_VERIFICATION_STATUSES = List.of(
            SevaVerificationStatus.AWAITING_VERIFICATION,
            SevaVerificationStatus.LATE_AWAITING_VERIFICATION
    );

    private static final List<SevaAssignmentStatus> ACTIVE_ASSIGNMENT_STATUSES = List.of(
            SevaAssignmentStatus.ASSIGNED,
            SevaAssignmentStatus.AWAITING_VERIFICATION,
            SevaAssignmentStatus.VERIFIED,
            SevaAssignmentStatus.LATE_AWAITING_VERIFICATION,
            SevaAssignmentStatus.LATE_VERIFIED
    );

    private final ImAppointmentRepository appointmentRepository;
    private final UserRepository userRepository;
    private final SevaCatalogueRepository catalogueRepository;
    private final SevaSlotRepository slotRepository;
    private final SevaRequestRepository requestRepository;
    private final SevaAssignmentRepository assignmentRepository;
    private final SevaCompletionReportRepository completionRepository;
    private final SevaAssignmentChangeRequestRepository changeRequestRepository;
    private final SevaAuditHistoryRepository auditRepository;
    private final NotificationService notificationService;
    private final SevaMapper sevaMapper;

    public ImServiceImpl(
            ImAppointmentRepository appointmentRepository,
            UserRepository userRepository,
            SevaCatalogueRepository catalogueRepository,
            SevaSlotRepository slotRepository,
            SevaRequestRepository requestRepository,
            SevaAssignmentRepository assignmentRepository,
            SevaCompletionReportRepository completionRepository,
            SevaAssignmentChangeRequestRepository changeRequestRepository,
            SevaAuditHistoryRepository auditRepository,
            NotificationService notificationService,
            SevaMapper sevaMapper
    ) {
        this.appointmentRepository = appointmentRepository;
        this.userRepository = userRepository;
        this.catalogueRepository = catalogueRepository;
        this.slotRepository = slotRepository;
        this.requestRepository = requestRepository;
        this.assignmentRepository = assignmentRepository;
        this.completionRepository = completionRepository;
        this.changeRequestRepository = changeRequestRepository;
        this.auditRepository = auditRepository;
        this.notificationService = notificationService;
        this.sevaMapper = sevaMapper;
    }

    @Override
    @Transactional(readOnly = true)
    public ImDashboardResponse getDashboard(AuthenticatedUser imUser) {
        User im = requireActiveIm(imUser);
        UUID centreId = im.getCentre().getId();

        long pendingRequests = requestRepository.countByCentreIdAndStatus(centreId, SevaRequestStatus.PENDING);
        long pendingCompletions = completionRepository
                .countByCentreIdAndVerificationStatusIn(centreId, PENDING_VERIFICATION_STATUSES);
        long pendingChanges = changeRequestRepository
                .countByCentreIdAndStatus(centreId, SevaChangeRequestStatus.PENDING);

        return new ImDashboardResponse(centreId, pendingRequests, pendingCompletions, pendingChanges, 0L);
    }

    @Override
    @Transactional(readOnly = true)
    public Page<SevaRequestResponse> listRequests(
            AuthenticatedUser imUser, SevaRequestStatus status, Pageable pageable) {
        User im = requireActiveIm(imUser);
        UUID centreId = im.getCentre().getId();
        Page<SevaRequest> page = status == null
                ? requestRepository.findByCentreIdOrderByCreatedAtAsc(centreId, pageable)
                : requestRepository.findByCentreIdAndStatusOrderByCreatedAtAsc(centreId, status, pageable);
        return page.map(sevaMapper::toRequestResponse);
    }

    @Override
    @Transactional
    public SevaAssignmentResponse createAssignment(
            AuthenticatedUser imUser, SevaAssignmentCreateRequest request) {
        User im = requireActiveIm(imUser);
        UUID centreId = im.getCentre().getId();

        User devotee = userRepository.findWithDetailsById(request.devoteeId())
                .orElseThrow(() -> new ResourceNotFoundException("Devotee", request.devoteeId()));

        if (!devotee.getCentre().getId().equals(centreId)) {
            throw new ForbiddenOperationException("CENTRE_MISMATCH", "Devotee does not belong to your centre.");
        }
        if (devotee.getAccountStatus() != AccountStatus.ACTIVE) {
            throw new BusinessConflictException("DEVOTEE_NOT_ACTIVE", "Only active devotees can be assigned Seva.");
        }
        if (devotee.isActiveIm()) {
            throw new BusinessConflictException("IM_EXEMPT_FROM_SEVA", "An active IM cannot be assigned Seva.");
        }
        if (devotee.getResidenceStatus() == ResidenceStatus.TEMPORARILY_INACTIVE) {
            throw new BusinessConflictException(
                    "TEMPORARILY_INACTIVE", "Temporarily inactive devotees are excluded from Seva allocation.");
        }

        SevaCatalogueItem seva = catalogueRepository
                .findByIdAndCentreIdAndActiveTrue(request.sevaId(), centreId)
                .orElseThrow(() -> new ResourceNotFoundException("SevaCatalogueItem", request.sevaId()));

        SevaSlot slot = slotRepository.findByIdAndCentreId(request.slotId(), centreId)
                .filter(SevaSlot::isActive)
                .orElseThrow(() -> new ResourceNotFoundException("SevaSlot", request.slotId()));

        long currentAssigned = assignmentRepository.countBySlotIdAndAssignmentDateAndStatusIn(
                slot.getId(), request.assignmentDate(), ACTIVE_ASSIGNMENT_STATUSES);
        if (currentAssigned >= slot.getCapacity()) {
            throw new BusinessConflictException(
                    "SLOT_CAPACITY_FULL", "This Seva slot has reached its configured capacity.");
        }

        SevaAssignment assignment = new SevaAssignment();
        assignment.setCentreId(centreId);
        assignment.setDevoteeId(devotee.getId());
        assignment.setDevoteeName(devotee.getFullName());
        assignment.setSevaId(seva.getId());
        assignment.setSevaName(seva.getName());
        assignment.setSlot(slot);
        assignment.setAssignmentDate(request.assignmentDate());
        assignment.setRequestId(request.requestId());
        assignment.setStatus(SevaAssignmentStatus.ASSIGNED);

        SevaAssignment saved = assignmentRepository.save(assignment);

        if (request.requestId() != null) {
            requestRepository.findById(request.requestId()).ifPresent(sevaReq -> {
                boolean isSame = sevaReq.getSevaId().equals(seva.getId())
                        && sevaReq.getSlotId().equals(slot.getId())
                        && sevaReq.getRequestedDate().equals(request.assignmentDate());
                sevaReq.setStatus(isSame ? SevaRequestStatus.ASSIGNED : SevaRequestStatus.ALTERNATIVE_SEVA_ASSIGNED);
                requestRepository.save(sevaReq);
            });
        }

        recordAudit("SEVA_ASSIGNMENT", saved.getId(), "ASSIGNED", im, null,
                seva.getName() + " @ " + slot.getName(), null);

        notificationService.notifyUser(
                devotee.getId(),
                "Seva Assigned",
                "You have been assigned " + seva.getName() + " on " + request.assignmentDate()
                        + " (" + slot.getName() + ").",
                "SEVA_ASSIGNMENT",
                false
        );

        return sevaMapper.toAssignmentResponse(saved);
    }

    @Override
    @Transactional
    public SevaAssignmentResponse updateAssignment(
            AuthenticatedUser imUser, UUID assignmentId, SevaAssignmentUpdateRequest request) {
        User im = requireActiveIm(imUser);
        UUID centreId = im.getCentre().getId();

        SevaAssignment assignment = assignmentRepository.findWithSlotById(assignmentId)
                .orElseThrow(() -> new ResourceNotFoundException("SevaAssignment", assignmentId));

        if (!assignment.getCentreId().equals(centreId)) {
            throw new ForbiddenOperationException("CENTRE_MISMATCH", "Assignment belongs to another centre.");
        }

        if (request.devoteeId() != null) {
            User devotee = userRepository.findWithDetailsById(request.devoteeId())
                    .orElseThrow(() -> new ResourceNotFoundException("Devotee", request.devoteeId()));
            if (devotee.isActiveIm()) {
                throw new BusinessConflictException("IM_EXEMPT_FROM_SEVA", "An active IM cannot be assigned Seva.");
            }
            assignment.setDevoteeId(devotee.getId());
            assignment.setDevoteeName(devotee.getFullName());
        }
        if (request.slotId() != null) {
            SevaSlot slot = slotRepository.findByIdAndCentreId(request.slotId(), centreId)
                    .orElseThrow(() -> new ResourceNotFoundException("SevaSlot", request.slotId()));
            assignment.setSlot(slot);
        }
        if (request.assignmentDate() != null) {
            assignment.setAssignmentDate(request.assignmentDate());
        }
        if (request.status() != null) {
            assignment.setStatus(request.status());
        }

        SevaAssignment saved = assignmentRepository.save(assignment);
        recordAudit("SEVA_ASSIGNMENT", saved.getId(), "UPDATED", im, null, saved.getStatus().name(), null);
        return sevaMapper.toAssignmentResponse(saved);
    }

    @Override
    @Transactional(readOnly = true)
    public Page<SevaSlotResponse> listSlots(AuthenticatedUser imUser, Pageable pageable) {
        User im = requireActiveIm(imUser);
        return slotRepository.findByCentreIdOrderByStartTimeAsc(im.getCentre().getId(), pageable)
                .map(s -> sevaMapper.toSlotResponse(s, null));
    }

    @Override
    @Transactional
    public SevaSlotResponse updateSlot(
            AuthenticatedUser imUser, UUID slotId, SevaSlotUpdateRequest request) {
        User im = requireActiveIm(imUser);
        SevaSlot slot = slotRepository.findByIdAndCentreId(slotId, im.getCentre().getId())
                .orElseThrow(() -> new ResourceNotFoundException("SevaSlot", slotId));

        if (request.capacity() != null) {
            slot.setCapacity(request.capacity());
        }
        if (request.active() != null) {
            slot.setActive(request.active());
        }
        return sevaMapper.toSlotResponse(slotRepository.save(slot), null);
    }

    @Override
    @Transactional(readOnly = true)
    public Page<SevaCompletionResponse> listPendingCompletions(AuthenticatedUser imUser, Pageable pageable) {
        User im = requireActiveIm(imUser);
        return completionRepository
                .findByCentreIdAndVerificationStatusInOrderByReportedAtAsc(
                        im.getCentre().getId(), PENDING_VERIFICATION_STATUSES, pageable)
                .map(sevaMapper::toCompletionResponse);
    }

    @Override
    @Transactional
    public SevaCompletionResponse decideCompletion(
            AuthenticatedUser imUser, UUID completionId, DecisionRequest decision) {
        User im = requireActiveIm(imUser);
        SevaCompletionReport report = completionRepository.findById(completionId)
                .orElseThrow(() -> new ResourceNotFoundException("SevaCompletionReport", completionId));

        if (!report.getCentreId().equals(im.getCentre().getId())) {
            throw new ForbiddenOperationException("CENTRE_MISMATCH", "Completion report belongs to another centre.");
        }
        if (!PENDING_VERIFICATION_STATUSES.contains(report.getVerificationStatus())) {
            throw new BusinessConflictException(
                    "COMPLETION_ALREADY_DECIDED",
                    "Completion report is already decided: " + report.getVerificationStatus());
        }

        SevaAssignment assignment = assignmentRepository.findWithSlotById(report.getAssignmentId())
                .orElseThrow(() -> new ResourceNotFoundException("SevaAssignment", report.getAssignmentId()));

        boolean wasLate = report.getVerificationStatus() == SevaVerificationStatus.LATE_AWAITING_VERIFICATION;
        report.setVerifiedById(im.getId());
        report.setVerifiedAt(Instant.now());

        if (decision.decision() == DecisionType.APPROVE) {
            SevaVerificationStatus vs = wasLate ? SevaVerificationStatus.LATE_VERIFIED : SevaVerificationStatus.VERIFIED;
            report.setVerificationStatus(vs);
            report.setRejectionReason(null);
            assignment.setStatus(wasLate ? SevaAssignmentStatus.LATE_VERIFIED : SevaAssignmentStatus.VERIFIED);
        } else {
            SevaVerificationStatus vs = wasLate ? SevaVerificationStatus.LATE_REJECTED : SevaVerificationStatus.REJECTED;
            report.setVerificationStatus(vs);
            report.setRejectionReason(decision.reason().trim());
            assignment.setStatus(wasLate ? SevaAssignmentStatus.LATE_REJECTED : SevaAssignmentStatus.REJECTED);

            notificationService.notifyUser(
                    report.getDevoteeId(),
                    "Seva Completion Rejected",
                    "Your completion report for " + assignment.getSevaName() + " was rejected. Reason: "
                            + report.getRejectionReason(),
                    "SEVA_COMPLETION_REJECTED",
                    true
            );
        }

        assignmentRepository.save(assignment);
        SevaCompletionReport saved = completionRepository.save(report);
        recordAudit("SEVA_ASSIGNMENT", assignment.getId(),
                "COMPLETION_" + saved.getVerificationStatus().name(), im,
                null, saved.getVerificationStatus().name(), saved.getRejectionReason());

        return sevaMapper.toCompletionResponse(saved);
    }

    @Override
    @Transactional(readOnly = true)
    public Page<SevaChangeRequestResponse> listChangeRequests(AuthenticatedUser imUser, Pageable pageable) {
        User im = requireActiveIm(imUser);
        return changeRequestRepository
                .findByCentreIdOrderByCreatedAtDesc(im.getCentre().getId(), pageable)
                .map(sevaMapper::toChangeResponse);
    }

    @Override
    @Transactional
    public SevaChangeRequestResponse decideChangeRequest(
            AuthenticatedUser imUser, UUID changeRequestId, DecisionRequest decision) {
        User im = requireActiveIm(imUser);
        SevaAssignmentChangeRequest cr = changeRequestRepository.findById(changeRequestId)
                .orElseThrow(() -> new ResourceNotFoundException("SevaAssignmentChangeRequest", changeRequestId));

        if (!cr.getCentreId().equals(im.getCentre().getId())) {
            throw new ForbiddenOperationException("CENTRE_MISMATCH", "Change request belongs to another centre.");
        }
        if (cr.getStatus() != SevaChangeRequestStatus.PENDING) {
            throw new BusinessConflictException(
                    "CHANGE_REQUEST_ALREADY_DECIDED", "Change request is already resolved: " + cr.getStatus());
        }

        if (decision.decision() == DecisionType.APPROVE) {
            cr.setStatus(SevaChangeRequestStatus.APPROVED);
            cr.setDecisionReason(null);

            SevaAssignment assignment = assignmentRepository.findWithSlotById(cr.getAssignmentId())
                    .orElseThrow(() -> new ResourceNotFoundException("SevaAssignment", cr.getAssignmentId()));
            if (cr.getRequestedSlotId() != null) {
                SevaSlot newSlot = slotRepository.findByIdAndCentreId(cr.getRequestedSlotId(), im.getCentre().getId())
                        .orElseThrow(() -> new ResourceNotFoundException("SevaSlot", cr.getRequestedSlotId()));
                assignment.setSlot(newSlot);
            }
            if (cr.getRequestedDate() != null) {
                assignment.setAssignmentDate(cr.getRequestedDate());
            }
            assignmentRepository.save(assignment);
        } else {
            cr.setStatus(SevaChangeRequestStatus.REJECTED);
            cr.setDecisionReason(decision.reason().trim());
        }

        SevaAssignmentChangeRequest saved = changeRequestRepository.save(cr);
        recordAudit("SEVA_ASSIGNMENT", cr.getAssignmentId(),
                "CHANGE_REQUEST_" + saved.getStatus().name(), im,
                "PENDING", saved.getStatus().name(), saved.getDecisionReason());
        return sevaMapper.toChangeResponse(saved);
    }

    @Override
    @Transactional(readOnly = true)
    public Page<SevaShortageItemResponse> listShortages(
            AuthenticatedUser imUser, LocalDate fromDate, LocalDate toDate, Pageable pageable) {
        User im = requireActiveIm(imUser);
        UUID centreId = im.getCentre().getId();
        LocalDate targetDate = fromDate != null ? fromDate : IstTimeUtil.todayIst();

        List<SevaSlot> slots = slotRepository
                .findByCentreIdAndActiveTrueOrderByStartTimeAsc(centreId, Pageable.unpaged())
                .getContent();
        List<SevaCatalogueItem> sevas = catalogueRepository
                .findByCentreIdAndActiveTrueOrderByNameAsc(centreId, Pageable.unpaged())
                .getContent();

        List<SevaShortageItemResponse> shortages = new ArrayList<>();
        if (!sevas.isEmpty()) {
            SevaCatalogueItem defaultSeva = sevas.get(0);
            for (SevaSlot slot : slots) {
                long assigned = assignmentRepository.countBySlotIdAndAssignmentDateAndStatusIn(
                        slot.getId(), targetDate, ACTIVE_ASSIGNMENT_STATUSES);
                if (assigned < slot.getCapacity()) {
                    shortages.add(new SevaShortageItemResponse(
                            defaultSeva.getId(),
                            defaultSeva.getName(),
                            sevaMapper.toSlotResponse(slot, (int) assigned),
                            targetDate,
                            slot.getCapacity(),
                            (int) assigned,
                            slot.getCapacity() - (int) assigned
                    ));
                }
            }
        }
        return new PageImpl<>(shortages, pageable, shortages.size());
    }

    @Override
    @Transactional(readOnly = true)
    public ImAppointmentResponse getCurrentAppointment(AuthenticatedUser actor, UUID centreId) {
        UUID targetCentreId = centreId != null ? centreId : actor.centreId();
        ImAppointment appointment = appointmentRepository
                .findByCentreIdAndStatus(targetCentreId, ImAppointmentStatus.ACTIVE)
                .orElseThrow(() -> new ResourceNotFoundException("ActiveImAppointment", targetCentreId));
        return toAppointmentResponse(appointment);
    }

    @Override
    @Transactional(readOnly = true)
    public Page<ImAppointmentResponse> getAppointmentHistory(
            AuthenticatedUser actor, UUID centreId, Pageable pageable) {
        UUID targetCentreId = centreId != null ? centreId : actor.centreId();
        return appointmentRepository.findByCentreIdOrderByStartedAtDesc(targetCentreId, pageable)
                .map(this::toAppointmentResponse);
    }

    @Override
    @Transactional
    public ImAppointmentResponse appointIm(AuthenticatedUser actor, ImAppointmentCreateRequest request) {
        User preacher = requireActivePreacher(actor.userId());
        if (!preacher.getCentre().getId().equals(request.centreId())) {
            throw new ForbiddenOperationException(
                    "CENTRE_MISMATCH", "You can only appoint an IM for your authorised centre.");
        }
        if (appointmentRepository.existsByCentreIdAndStatus(request.centreId(), ImAppointmentStatus.ACTIVE)) {
            throw new BusinessConflictException(
                    "ACTIVE_IM_EXISTS",
                    "An active IM appointment already exists for this centre. Terminate it before appointing a new IM.");
        }

        User candidate = userRepository.findWithDetailsById(request.devoteeId())
                .orElseThrow(() -> new ResourceNotFoundException("Devotee", request.devoteeId()));

        if (!candidate.getCentre().getId().equals(request.centreId())) {
            throw new BadRequestException("CENTRE_MISMATCH", "IM candidate must belong to the target centre.");
        }
        if (candidate.getRole() != UserRole.DEVOTEE) {
            throw new BusinessConflictException(
                    "PREACHER_CANNOT_BE_IM", "A preacher account can never be appointed as IM.");
        }
        if (candidate.getAccountStatus() != AccountStatus.ACTIVE) {
            throw new BusinessConflictException(
                    "CANDIDATE_NOT_ACTIVE", "Only an active devotee account can be appointed as IM.");
        }

        candidate.setActiveIm(true);
        userRepository.save(candidate);

        ImAppointment appointment = new ImAppointment();
        appointment.setCentreId(request.centreId());
        appointment.setDevoteeId(candidate.getId());
        appointment.setDevoteeName(candidate.getFullName());
        appointment.setStatus(ImAppointmentStatus.ACTIVE);
        appointment.setStartedAt(Instant.now());
        appointment.setAppointedById(preacher.getId());
        appointment.setNotes(request.notes() != null ? request.notes().trim() : null);

        return toAppointmentResponse(appointmentRepository.save(appointment));
    }

    @Override
    @Transactional
    public ImAppointmentResponse terminateAppointment(
            AuthenticatedUser actor, UUID appointmentId, ImAppointmentTerminateRequest request) {
        User preacher = requireActivePreacher(actor.userId());
        ImAppointment appointment = appointmentRepository.findById(appointmentId)
                .orElseThrow(() -> new ResourceNotFoundException("ImAppointment", appointmentId));

        if (!preacher.getCentre().getId().equals(appointment.getCentreId())) {
            throw new ForbiddenOperationException(
                    "CENTRE_MISMATCH", "You can only terminate IM appointments in your authorised centre.");
        }
        if (appointment.getStatus() != ImAppointmentStatus.ACTIVE) {
            throw new BusinessConflictException(
                    "APPOINTMENT_NOT_ACTIVE", "This IM appointment has already ended.");
        }

        appointment.setStatus(ImAppointmentStatus.ENDED);
        appointment.setEndedAt(Instant.now());
        appointment.setEndedById(preacher.getId());
        if (request != null && request.reason() != null) {
            appointment.setTerminationReason(request.reason().trim());
        }

        userRepository.findById(appointment.getDevoteeId()).ifPresent(devotee -> {
            devotee.setActiveIm(false);
            userRepository.save(devotee);
        });

        return toAppointmentResponse(appointmentRepository.save(appointment));
    }

    private User requireActiveIm(AuthenticatedUser actor) {
        User user = userRepository.findWithDetailsById(actor.userId())
                .orElseThrow(() -> new ResourceNotFoundException("User", actor.userId()));
        if (!user.isActiveIm() || user.getRole() != UserRole.DEVOTEE || user.getAccountStatus() != AccountStatus.ACTIVE) {
            throw new ForbiddenOperationException(
                    "IM_ACCESS_REQUIRED", "Only an active appointed IM may perform this action.");
        }
        return user;
    }

    private User requireActivePreacher(UUID preacherId) {
        User preacher = userRepository.findWithDetailsById(preacherId)
                .orElseThrow(() -> new ResourceNotFoundException("Preacher", preacherId));
        if (preacher.getRole() != UserRole.PREACHER || preacher.getAccountStatus() != AccountStatus.ACTIVE) {
            throw new ForbiddenOperationException(
                    "PREACHER_ACCESS_REQUIRED", "Only an active authorised preacher may manage IM appointments.");
        }
        return preacher;
    }

    private void recordAudit(
            String entityType, UUID entityId, String action, User actor,
            String prevValue, String newValue, String reason) {
        auditRepository.save(new SevaAuditHistory(
                entityType, entityId, action, actor.getId(), actor.getFullName(),
                prevValue, newValue, reason));
    }

    private ImAppointmentResponse toAppointmentResponse(ImAppointment a) {
        return new ImAppointmentResponse(
                a.getId(),
                a.getCentreId(),
                a.getDevoteeId(),
                a.getDevoteeName(),
                a.getStatus().name(),
                a.getStartedAt(),
                a.getEndedAt()
        );
    }
}
