package com.sadhana.counsellor.service;

import com.sadhana.common.dto.DecisionRequest;
import com.sadhana.common.dto.DecisionType;
import com.sadhana.common.exception.BadRequestException;
import com.sadhana.common.exception.BusinessConflictException;
import com.sadhana.common.exception.ForbiddenOperationException;
import com.sadhana.common.exception.ResourceNotFoundException;
import com.sadhana.counsellor.dto.CounsellorChangeCreateRequest;
import com.sadhana.counsellor.dto.CounsellorChangeResponse;
import com.sadhana.counsellor.dto.CounsellorMapper;
import com.sadhana.counsellor.entity.CounsellorChangeRequest;
import com.sadhana.counsellor.entity.CounsellorChangeStatus;
import com.sadhana.counsellor.repository.CounsellorChangeRequestRepository;
import com.sadhana.registration.dto.CounsellorSummaryResponse;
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
import java.util.UUID;

@Service
public class CounsellorServiceImpl implements CounsellorService {

    private final UserRepository userRepository;
    private final CounsellorChangeRequestRepository changeRequestRepository;
    private final UserAuditHistoryRepository auditHistoryRepository;
    private final CounsellorMapper mapper;

    public CounsellorServiceImpl(
            UserRepository userRepository,
            CounsellorChangeRequestRepository changeRequestRepository,
            UserAuditHistoryRepository auditHistoryRepository,
            CounsellorMapper mapper
    ) {
        this.userRepository = userRepository;
        this.changeRequestRepository = changeRequestRepository;
        this.auditHistoryRepository = auditHistoryRepository;
        this.mapper = mapper;
    }

    @Override
    @Transactional(readOnly = true)
    public Page<CounsellorSummaryResponse> listAvailableCounsellors(UUID centreId, Pageable pageable) {
        Page<User> page = centreId == null
                ? userRepository.findByRoleAndAccountStatusOrderByFullNameAsc(
                        UserRole.PREACHER, AccountStatus.ACTIVE, pageable)
                : userRepository.findByRoleAndCentreIdAndAccountStatusOrderByFullNameAsc(
                        UserRole.PREACHER, centreId, AccountStatus.ACTIVE, pageable);

        return page.map(p -> new CounsellorSummaryResponse(
                p.getId(), p.getFullName(), p.getCentre().getId(), p.getCentre().getName()));
    }

    @Override
    @Transactional
    public CounsellorChangeResponse submitChangeRequest(UUID devoteeId, CounsellorChangeCreateRequest request) {
        User devotee = userRepository.findWithDetailsById(devoteeId)
                .orElseThrow(() -> new ResourceNotFoundException("User", devoteeId));

        if (devotee.getCounsellor() == null) {
            throw new BusinessConflictException(
                    "NO_CURRENT_COUNSELLOR", "You do not have an assigned current counsellor.");
        }
        if (devotee.getCounsellor().getId().equals(request.requestedCounsellorId())) {
            throw new BadRequestException(
                    "SAME_COUNSELLOR", "Requested counsellor is already your current counsellor.");
        }
        if (devoteeId.equals(request.requestedCounsellorId())) {
            throw new BadRequestException(
                    "SELF_COUNSELLOR_FORBIDDEN", "You cannot select yourself as your counsellor.");
        }
        if (changeRequestRepository.existsByDevoteeIdAndStatus(devoteeId, CounsellorChangeStatus.PENDING)) {
            throw new BusinessConflictException(
                    "PENDING_REQUEST_EXISTS", "You already have a pending counsellor change request.");
        }

        User requested = userRepository.findWithDetailsById(request.requestedCounsellorId())
                .orElseThrow(() -> new ResourceNotFoundException("Counsellor", request.requestedCounsellorId()));

        if (requested.getRole() != UserRole.PREACHER || requested.getAccountStatus() != AccountStatus.ACTIVE) {
            throw new BadRequestException(
                    "INVALID_COUNSELLOR", "Selected counsellor must be an active registered preacher.");
        }

        CounsellorChangeRequest entity = new CounsellorChangeRequest();
        entity.setDevotee(devotee);
        entity.setCurrentCounsellor(devotee.getCounsellor());
        entity.setRequestedCounsellor(requested);
        entity.setStatus(CounsellorChangeStatus.PENDING);
        entity.setReason(request.reason() != null ? request.reason().trim() : null);

        return mapper.toResponse(changeRequestRepository.save(entity));
    }

    @Override
    @Transactional(readOnly = true)
    public Page<CounsellorChangeResponse> listMyRequests(UUID devoteeId, Pageable pageable) {
        return changeRequestRepository.findByDevoteeIdOrderByCreatedAtDesc(devoteeId, pageable)
                .map(mapper::toResponse);
    }

    @Override
    @Transactional(readOnly = true)
    public Page<CounsellorChangeResponse> listPendingForCounsellor(UUID counsellorId, Pageable pageable) {
        return changeRequestRepository
                .findByCurrentCounsellorIdAndStatusOrderByCreatedAtAsc(
                        counsellorId, CounsellorChangeStatus.PENDING, pageable)
                .map(mapper::toResponse);
    }

    @Override
    @Transactional
    public CounsellorChangeResponse decideChangeRequest(
            UUID counsellorId, UUID requestId, DecisionRequest decision) {
        CounsellorChangeRequest req = changeRequestRepository.findWithDetailsById(requestId)
                .orElseThrow(() -> new ResourceNotFoundException("CounsellorChangeRequest", requestId));

        if (!req.getCurrentCounsellor().getId().equals(counsellorId)) {
            throw new ForbiddenOperationException(
                    "ONLY_CURRENT_COUNSELLOR_ALLOWED",
                    "Only the devotee's current assigned counsellor can approve or reject this request.");
        }
        if (req.getDevotee().getId().equals(counsellorId)) {
            throw new ForbiddenOperationException(
                    "SELF_APPROVAL_FORBIDDEN", "You cannot approve your own request.");
        }
        if (req.getStatus() != CounsellorChangeStatus.PENDING) {
            throw new BusinessConflictException(
                    "REQUEST_ALREADY_DECIDED", "Request is already resolved with status: " + req.getStatus());
        }

        User devotee = req.getDevotee();
        User currentCounsellor = req.getCurrentCounsellor();
        req.setReviewedAt(Instant.now());

        if (decision.decision() == DecisionType.APPROVE) {
            req.setStatus(CounsellorChangeStatus.APPROVED);
            req.setDecisionReason(null);
            devotee.setCounsellor(req.getRequestedCounsellor());
            userRepository.save(devotee);

            auditHistoryRepository.save(new UserAuditHistory(
                    devotee.getId(),
                    "COUNSELLOR_CHANGED",
                    currentCounsellor.getId(),
                    currentCounsellor.getFullName(),
                    currentCounsellor.getFullName() + " (" + currentCounsellor.getUniqueId() + ")",
                    req.getRequestedCounsellor().getFullName()
                            + " (" + req.getRequestedCounsellor().getUniqueId() + ")",
                    req.getReason()
            ));
        } else {
            req.setStatus(CounsellorChangeStatus.REJECTED);
            req.setDecisionReason(decision.reason().trim());

            auditHistoryRepository.save(new UserAuditHistory(
                    devotee.getId(),
                    "COUNSELLOR_CHANGE_REJECTED",
                    currentCounsellor.getId(),
                    currentCounsellor.getFullName(),
                    currentCounsellor.getFullName(),
                    currentCounsellor.getFullName(),
                    req.getDecisionReason()
            ));
        }

        return mapper.toResponse(changeRequestRepository.save(req));
    }

    @Override
    @Transactional
    public void cancelChangeRequest(UUID devoteeId, UUID requestId) {
        CounsellorChangeRequest req = changeRequestRepository.findWithDetailsById(requestId)
                .orElseThrow(() -> new ResourceNotFoundException("CounsellorChangeRequest", requestId));
        if (!req.getDevotee().getId().equals(devoteeId)) {
            throw new ForbiddenOperationException(
                    "NOT_REQUEST_OWNER", "You can only cancel your own counsellor change request.");
        }
        if (req.getStatus() != CounsellorChangeStatus.PENDING) {
            throw new BusinessConflictException(
                    "REQUEST_NOT_PENDING", "Only pending requests can be cancelled.");
        }
        req.setStatus(CounsellorChangeStatus.CANCELLED);
        changeRequestRepository.save(req);
    }
}
