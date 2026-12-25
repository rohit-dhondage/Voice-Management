package com.sadhana.user.service;

import com.sadhana.common.dto.DecisionRequest;
import com.sadhana.common.dto.DecisionType;
import com.sadhana.common.exception.BadRequestException;
import com.sadhana.common.exception.BusinessConflictException;
import com.sadhana.common.exception.ForbiddenOperationException;
import com.sadhana.common.exception.ResourceNotFoundException;
import com.sadhana.user.dto.ResidenceStatusChangeCreateRequest;
import com.sadhana.user.dto.ResidenceStatusChangeResponse;
import com.sadhana.user.entity.ResidenceStatusChangeRequest;
import com.sadhana.user.entity.ResidenceStatusChangeStatus;
import com.sadhana.user.entity.User;
import com.sadhana.user.entity.UserAuditHistory;
import com.sadhana.user.repository.ResidenceStatusChangeRequestRepository;
import com.sadhana.user.repository.UserAuditHistoryRepository;
import com.sadhana.user.repository.UserRepository;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.UUID;

@Service
public class ResidenceStatusServiceImpl implements ResidenceStatusService {

    private final ResidenceStatusChangeRequestRepository requestRepository;
    private final UserRepository userRepository;
    private final UserAuditHistoryRepository auditHistoryRepository;

    public ResidenceStatusServiceImpl(
            ResidenceStatusChangeRequestRepository requestRepository,
            UserRepository userRepository,
            UserAuditHistoryRepository auditHistoryRepository
    ) {
        this.requestRepository = requestRepository;
        this.userRepository = userRepository;
        this.auditHistoryRepository = auditHistoryRepository;
    }

    @Override
    @Transactional
    public ResidenceStatusChangeResponse submitRequest(UUID userId, ResidenceStatusChangeCreateRequest request) {
        User user = userRepository.findWithDetailsById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User", userId));

        if (user.getCounsellor() == null) {
            throw new BusinessConflictException(
                    "NO_COUNSELLOR_ASSIGNED", "A counsellor must be assigned to request a residence status change.");
        }
        if (user.getResidenceStatus() == request.requestedStatus()) {
            throw new BadRequestException(
                    "SAME_RESIDENCE_STATUS", "Requested residence status is already your current status.");
        }
        if (requestRepository.existsByUserIdAndStatus(userId, ResidenceStatusChangeStatus.PENDING)) {
            throw new BusinessConflictException(
                    "PENDING_REQUEST_EXISTS", "You already have a pending residence status change request.");
        }

        ResidenceStatusChangeRequest entity = new ResidenceStatusChangeRequest();
        entity.setUser(user);
        entity.setCounsellorId(user.getCounsellor().getId());
        entity.setPreviousStatus(user.getResidenceStatus());
        entity.setRequestedStatus(request.requestedStatus());
        entity.setStatus(ResidenceStatusChangeStatus.PENDING);
        entity.setReason(request.reason() != null ? request.reason().trim() : null);

        return toResponse(requestRepository.save(entity));
    }

    @Override
    @Transactional(readOnly = true)
    public Page<ResidenceStatusChangeResponse> listMyRequests(UUID userId, Pageable pageable) {
        return requestRepository.findByUserIdOrderByCreatedAtDesc(userId, pageable)
                .map(this::toResponse);
    }

    @Override
    @Transactional(readOnly = true)
    public Page<ResidenceStatusChangeResponse> listPendingForCounsellor(UUID counsellorId, Pageable pageable) {
        return requestRepository
                .findByCounsellorIdAndStatusOrderByCreatedAtAsc(
                        counsellorId, ResidenceStatusChangeStatus.PENDING, pageable)
                .map(this::toResponse);
    }

    @Override
    @Transactional
    public ResidenceStatusChangeResponse decideRequest(
            UUID counsellorId, UUID requestId, DecisionRequest decision) {
        ResidenceStatusChangeRequest req = requestRepository.findWithUserById(requestId)
                .orElseThrow(() -> new ResourceNotFoundException("ResidenceStatusChangeRequest", requestId));

        if (!req.getCounsellorId().equals(counsellorId)) {
            throw new ForbiddenOperationException(
                    "ONLY_CURRENT_COUNSELLOR_ALLOWED",
                    "Only the devotee's current assigned counsellor can approve or reject this request.");
        }
        if (req.getUser().getId().equals(counsellorId)) {
            throw new ForbiddenOperationException(
                    "SELF_APPROVAL_FORBIDDEN", "You cannot approve your own request.");
        }
        if (req.getStatus() != ResidenceStatusChangeStatus.PENDING) {
            throw new BusinessConflictException(
                    "REQUEST_ALREADY_DECIDED", "Request is already resolved with status: " + req.getStatus());
        }

        User counsellor = userRepository.findById(counsellorId)
                .orElseThrow(() -> new ResourceNotFoundException("User", counsellorId));
        User devotee = req.getUser();
        req.setReviewedById(counsellorId);
        req.setReviewedAt(Instant.now());

        if (decision.decision() == DecisionType.APPROVE) {
            req.setStatus(ResidenceStatusChangeStatus.APPROVED);
            req.setDecisionReason(null);
            devotee.setResidenceStatus(req.getRequestedStatus());
            userRepository.save(devotee);

            auditHistoryRepository.save(new UserAuditHistory(
                    devotee.getId(),
                    "RESIDENCE_STATUS_CHANGED",
                    counsellor.getId(),
                    counsellor.getFullName(),
                    req.getPreviousStatus().name(),
                    req.getRequestedStatus().name(),
                    req.getReason()
            ));
        } else {
            req.setStatus(ResidenceStatusChangeStatus.REJECTED);
            req.setDecisionReason(decision.reason().trim());

            auditHistoryRepository.save(new UserAuditHistory(
                    devotee.getId(),
                    "RESIDENCE_STATUS_CHANGE_REJECTED",
                    counsellor.getId(),
                    counsellor.getFullName(),
                    req.getPreviousStatus().name(),
                    req.getRequestedStatus().name(),
                    req.getDecisionReason()
            ));
        }

        return toResponse(requestRepository.save(req));
    }

    @Override
    @Transactional
    public void cancelRequest(UUID userId, UUID requestId) {
        ResidenceStatusChangeRequest req = requestRepository.findWithUserById(requestId)
                .orElseThrow(() -> new ResourceNotFoundException("ResidenceStatusChangeRequest", requestId));
        if (!req.getUser().getId().equals(userId)) {
            throw new ForbiddenOperationException(
                    "NOT_REQUEST_OWNER", "You can only cancel your own residence status change request.");
        }
        if (req.getStatus() != ResidenceStatusChangeStatus.PENDING) {
            throw new BusinessConflictException(
                    "REQUEST_NOT_PENDING", "Only pending requests can be cancelled.");
        }
        req.setStatus(ResidenceStatusChangeStatus.CANCELLED);
        requestRepository.save(req);
    }

    private ResidenceStatusChangeResponse toResponse(ResidenceStatusChangeRequest req) {
        return new ResidenceStatusChangeResponse(
                req.getId(),
                req.getUser().getId(),
                req.getPreviousStatus().name(),
                req.getRequestedStatus().name(),
                req.getStatus().name(),
                req.getReason(),
                req.getDecisionReason(),
                req.getReviewedAt(),
                req.getCreatedAt()
        );
    }
}
