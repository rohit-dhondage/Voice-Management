package com.sadhana.centre.service;

import com.sadhana.centre.dto.CentreTransferCreateRequest;
import com.sadhana.centre.dto.CentreTransferMapper;
import com.sadhana.centre.dto.CentreTransferResponse;
import com.sadhana.centre.entity.Centre;
import com.sadhana.centre.entity.CentreTransferRequest;
import com.sadhana.centre.entity.CentreTransferStatus;
import com.sadhana.centre.repository.CentreRepository;
import com.sadhana.centre.repository.CentreTransferRequestRepository;
import com.sadhana.common.dto.DecisionRequest;
import com.sadhana.common.dto.DecisionType;
import com.sadhana.common.exception.BadRequestException;
import com.sadhana.common.exception.BusinessConflictException;
import com.sadhana.common.exception.ForbiddenOperationException;
import com.sadhana.common.exception.ResourceNotFoundException;
import com.sadhana.user.dto.AuditHistoryItemResponse;
import com.sadhana.user.dto.UserProfileMapper;
import com.sadhana.user.entity.AccountStatus;
import com.sadhana.user.entity.User;
import com.sadhana.user.entity.UserAuditHistory;
import com.sadhana.user.entity.UserRole;
import com.sadhana.user.repository.UserAuditHistoryRepository;
import com.sadhana.user.repository.UserRepository;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

@Service
public class CentreTransferServiceImpl implements CentreTransferService {

    private static final List<CentreTransferStatus> ACTIVE_STATUSES = List.of(
            CentreTransferStatus.PENDING_CURRENT_COUNSELLOR,
            CentreTransferStatus.PENDING_DESTINATION_PREACHER
    );

    private final CentreTransferRequestRepository transferRepository;
    private final CentreRepository centreRepository;
    private final UserRepository userRepository;
    private final UserAuditHistoryRepository auditHistoryRepository;
    private final CentreTransferMapper mapper;
    private final UserProfileMapper userProfileMapper;

    public CentreTransferServiceImpl(
            CentreTransferRequestRepository transferRepository,
            CentreRepository centreRepository,
            UserRepository userRepository,
            UserAuditHistoryRepository auditHistoryRepository,
            CentreTransferMapper mapper,
            UserProfileMapper userProfileMapper
    ) {
        this.transferRepository = transferRepository;
        this.centreRepository = centreRepository;
        this.userRepository = userRepository;
        this.auditHistoryRepository = auditHistoryRepository;
        this.mapper = mapper;
        this.userProfileMapper = userProfileMapper;
    }

    @Override
    @Transactional
    public CentreTransferResponse submitTransferRequest(UUID userId, CentreTransferCreateRequest request) {
        User user = userRepository.findWithDetailsById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User", userId));

        if (user.getCounsellor() == null) {
            throw new BusinessConflictException(
                    "NO_COUNSELLOR_ASSIGNED", "A counsellor must be assigned before requesting a centre transfer.");
        }
        if (user.getCentre().getId().equals(request.destinationCentreId())) {
            throw new BadRequestException(
                    "SAME_CENTRE", "Destination centre must be different from your current centre.");
        }
        if (transferRepository.existsByUserIdAndStatusIn(userId, ACTIVE_STATUSES)) {
            throw new BusinessConflictException(
                    "PENDING_TRANSFER_EXISTS", "You already have a pending centre transfer request.");
        }

        Centre destination = centreRepository.findByIdAndActiveTrue(request.destinationCentreId())
                .orElseThrow(() -> new ResourceNotFoundException("Centre", request.destinationCentreId()));

        CentreTransferRequest entity = new CentreTransferRequest();
        entity.setUser(user);
        entity.setSourceCentre(user.getCentre());
        entity.setDestinationCentre(destination);
        entity.setCurrentCounsellorId(user.getCounsellor().getId());
        entity.setStatus(CentreTransferStatus.PENDING_CURRENT_COUNSELLOR);
        entity.setReason(request.reason() != null ? request.reason().trim() : null);

        return mapper.toResponse(transferRepository.save(entity));
    }

    @Override
    @Transactional(readOnly = true)
    public Page<CentreTransferResponse> listMyTransferRequests(UUID userId, Pageable pageable) {
        return transferRepository.findByUserIdOrderByCreatedAtDesc(userId, pageable)
                .map(mapper::toResponse);
    }

    @Override
    @Transactional(readOnly = true)
    public Page<CentreTransferResponse> listPendingForPreacher(UUID preacherId, Pageable pageable) {
        User preacher = loadActivePreacher(preacherId);
        return transferRepository
                .findPendingForPreacher(preacherId, preacher.getCentre().getId(), pageable)
                .map(mapper::toResponse);
    }

    @Override
    @Transactional
    public CentreTransferResponse decideTransferRequest(
            UUID preacherId, UUID requestId, DecisionRequest decision) {
        User preacher = loadActivePreacher(preacherId);
        CentreTransferRequest req = transferRepository.findWithDetailsById(requestId)
                .orElseThrow(() -> new ResourceNotFoundException("CentreTransferRequest", requestId));

        if (req.getUser().getId().equals(preacherId)) {
            throw new ForbiddenOperationException(
                    "SELF_APPROVAL_FORBIDDEN", "You cannot approve or reject your own centre transfer.");
        }

        Instant now = Instant.now();

        if (req.getStatus() == CentreTransferStatus.PENDING_CURRENT_COUNSELLOR) {
            if (!req.getCurrentCounsellorId().equals(preacherId)) {
                throw new ForbiddenOperationException(
                        "COUNSELLOR_APPROVAL_REQUIRED",
                        "Stage 1 requires approval from the devotee's current assigned counsellor.");
            }
            req.setCounsellorDecidedById(preacherId);
            req.setCounsellorDecidedAt(now);

            if (decision.decision() == DecisionType.APPROVE) {
                req.setStatus(CentreTransferStatus.PENDING_DESTINATION_PREACHER);
                req.setDecisionReason(null);
            } else {
                req.setStatus(CentreTransferStatus.REJECTED);
                req.setDecisionReason(decision.reason().trim());
                recordTransferAudit(req.getUser(), preacher, "CENTRE_TRANSFER_REJECTED",
                        req.getSourceCentre().getName(), req.getDestinationCentre().getName(),
                        req.getDecisionReason());
            }
        } else if (req.getStatus() == CentreTransferStatus.PENDING_DESTINATION_PREACHER) {
            if (!req.getDestinationCentre().getId().equals(preacher.getCentre().getId())) {
                throw new ForbiddenOperationException(
                        "DESTINATION_PREACHER_REQUIRED",
                        "Stage 2 requires approval from a designated preacher of the destination centre.");
            }
            req.setDestinationPreacherDecidedById(preacherId);
            req.setDestinationPreacherDecidedAt(now);

            if (decision.decision() == DecisionType.APPROVE) {
                req.setStatus(CentreTransferStatus.APPROVED);
                req.setDecisionReason(null);

                User devotee = req.getUser();
                Centre destination = req.getDestinationCentre();
                String oldMemberId = devotee.getUniqueId();
                String oldCentreName = req.getSourceCentre().getName();
                String newMemberId = destination.allocateNextMemberId();

                devotee.setCentre(destination);
                devotee.setUniqueId(newMemberId);
                req.setGeneratedUniqueId(newMemberId);

                centreRepository.save(destination);
                userRepository.save(devotee);

                recordTransferAudit(devotee, preacher, "CENTRE_TRANSFERRED",
                        oldCentreName + " [" + oldMemberId + "]",
                        destination.getName() + " [" + newMemberId + "]",
                        req.getReason());
            } else {
                req.setStatus(CentreTransferStatus.REJECTED);
                req.setDecisionReason(decision.reason().trim());
                recordTransferAudit(req.getUser(), preacher, "CENTRE_TRANSFER_REJECTED",
                        req.getSourceCentre().getName(), req.getDestinationCentre().getName(),
                        req.getDecisionReason());
            }
        } else {
            throw new BusinessConflictException(
                    "TRANSFER_ALREADY_RESOLVED",
                    "Centre transfer request is already resolved with status: " + req.getStatus());
        }

        return mapper.toResponse(transferRepository.save(req));
    }

    @Override
    @Transactional(readOnly = true)
    public List<AuditHistoryItemResponse> getMyCentreHistory(UUID userId) {
        return auditHistoryRepository.findByUserIdOrderByCreatedAtDesc(userId, Pageable.unpaged())
                .stream()
                .filter(h -> h.getAction().startsWith("CENTRE_TRANSFER"))
                .map(userProfileMapper::toAuditResponse)
                .toList();
    }

    private User loadActivePreacher(UUID preacherId) {
        User preacher = userRepository.findWithDetailsById(preacherId)
                .orElseThrow(() -> new ResourceNotFoundException("Preacher", preacherId));
        if (preacher.getRole() != UserRole.PREACHER || preacher.getAccountStatus() != AccountStatus.ACTIVE) {
            throw new ForbiddenOperationException(
                    "PREACHER_ACCESS_REQUIRED", "Only active registered preachers may perform this action.");
        }
        return preacher;
    }

    private void recordTransferAudit(
            User devotee, User actor, String action, String previousValue, String newValue, String reason) {
        auditHistoryRepository.save(new UserAuditHistory(
                devotee.getId(),
                action,
                actor.getId(),
                actor.getFullName(),
                previousValue,
                newValue,
                reason
        ));
    }
}
