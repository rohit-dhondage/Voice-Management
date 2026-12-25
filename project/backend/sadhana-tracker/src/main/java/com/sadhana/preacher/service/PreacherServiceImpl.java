package com.sadhana.preacher.service;

import com.sadhana.common.dto.DecisionRequest;
import com.sadhana.common.dto.DecisionType;
import com.sadhana.common.exception.BusinessConflictException;
import com.sadhana.common.exception.ForbiddenOperationException;
import com.sadhana.common.exception.ResourceNotFoundException;
import com.sadhana.preacher.dto.DevoteeSummaryResponse;
import com.sadhana.preacher.dto.PreacherDashboardResponse;
import com.sadhana.registration.dto.RegistrationMapper;
import com.sadhana.registration.dto.RegistrationStatusResponse;
import com.sadhana.registration.dto.RegistrationSummaryResponse;
import com.sadhana.registration.entity.RegistrationRequest;
import com.sadhana.registration.entity.RegistrationStatus;
import com.sadhana.registration.entity.RegistrationType;
import com.sadhana.registration.repository.RegistrationRequestRepository;
import com.sadhana.user.entity.AccountStatus;
import com.sadhana.user.entity.ResidenceStatus;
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
public class PreacherServiceImpl implements PreacherService {

    private final UserRepository userRepository;
    private final RegistrationRequestRepository registrationRepository;
    private final UserAuditHistoryRepository auditHistoryRepository;
    private final RegistrationMapper registrationMapper;

    public PreacherServiceImpl(
            UserRepository userRepository,
            RegistrationRequestRepository registrationRepository,
            UserAuditHistoryRepository auditHistoryRepository,
            RegistrationMapper registrationMapper
    ) {
        this.userRepository = userRepository;
        this.registrationRepository = registrationRepository;
        this.auditHistoryRepository = auditHistoryRepository;
        this.registrationMapper = registrationMapper;
    }

    @Override
    @Transactional(readOnly = true)
    public PreacherDashboardResponse getDashboard(UUID preacherId) {
        User preacher = loadActivePreacher(preacherId);
        UUID centreId = preacher.getCentre().getId();

        long counseleeCount = userRepository.countByCounsellorIdAndAccountStatus(
                preacherId, AccountStatus.ACTIVE);
        long centreResidentCount = userRepository.countByCentreIdAndResidenceStatusAndAccountStatus(
                centreId, ResidenceStatus.ACTIVE_RESIDENT, AccountStatus.ACTIVE);
        long pendingRegistrations = registrationRepository.countByCentreIdAndRegistrationTypeAndStatus(
                centreId, RegistrationType.DEVOTEE, RegistrationStatus.PENDING);

        return new PreacherDashboardResponse(counseleeCount, centreResidentCount, pendingRegistrations, 0L);
    }

    @Override
    @Transactional(readOnly = true)
    public Page<DevoteeSummaryResponse> listAssignedCounselees(UUID preacherId, Pageable pageable) {
        loadActivePreacher(preacherId);
        return userRepository
                .findByCounsellorIdAndAccountStatusOrderByFullNameAsc(preacherId, AccountStatus.ACTIVE, pageable)
                .map(this::toDevoteeSummary);
    }

    @Override
    @Transactional(readOnly = true)
    public Page<DevoteeSummaryResponse> listCentreResidents(UUID preacherId, Pageable pageable) {
        User preacher = loadActivePreacher(preacherId);
        return userRepository
                .findByCentreIdAndResidenceStatusAndAccountStatusOrderByFullNameAsc(
                        preacher.getCentre().getId(),
                        ResidenceStatus.ACTIVE_RESIDENT,
                        AccountStatus.ACTIVE,
                        pageable)
                .map(this::toDevoteeSummary);
    }

    @Override
    @Transactional(readOnly = true)
    public Page<RegistrationSummaryResponse> listPendingDevoteeRegistrations(UUID preacherId, Pageable pageable) {
        User preacher = loadActivePreacher(preacherId);
        return registrationRepository
                .findByCentreIdAndRegistrationTypeAndStatusOrderBySubmittedAtAsc(
                        preacher.getCentre().getId(),
                        RegistrationType.DEVOTEE,
                        RegistrationStatus.PENDING,
                        pageable)
                .map(registrationMapper::toSummaryResponse);
    }

    @Override
    @Transactional
    public RegistrationStatusResponse decideDevoteeRegistration(
            UUID preacherId, UUID registrationId, DecisionRequest request) {
        return decideRegistration(preacherId, registrationId, RegistrationType.DEVOTEE, request);
    }

    @Override
    @Transactional(readOnly = true)
    public Page<RegistrationSummaryResponse> listPendingPreacherOnboarding(UUID preacherId, Pageable pageable) {
        User preacher = loadActivePreacher(preacherId);
        UUID headId = preacher.getCentre().getHeadPreacherId();
        if (headId == null || !headId.equals(preacherId)) {
            return Page.empty(pageable);
        }
        return registrationRepository
                .findByCentreIdAndRegistrationTypeAndStatusOrderBySubmittedAtAsc(
                        preacher.getCentre().getId(),
                        RegistrationType.PREACHER,
                        RegistrationStatus.PENDING,
                        pageable)
                .map(registrationMapper::toSummaryResponse);
    }

    @Override
    @Transactional
    public RegistrationStatusResponse decidePreacherOnboarding(
            UUID preacherId, UUID registrationId, DecisionRequest request) {
        return decideRegistration(preacherId, registrationId, RegistrationType.PREACHER, request);
    }

    private RegistrationStatusResponse decideRegistration(
            UUID preacherId,
            UUID registrationId,
            RegistrationType expectedType,
            DecisionRequest request
    ) {
        User preacher = loadActivePreacher(preacherId);
        RegistrationRequest regRequest = registrationRepository.findWithDetailsById(registrationId)
                .orElseThrow(() -> new ResourceNotFoundException("Registration", registrationId));

        if (regRequest.getRegistrationType() != expectedType) {
            throw new ResourceNotFoundException("Registration", registrationId);
        }
        if (!regRequest.getCentre().getId().equals(preacher.getCentre().getId())) {
            throw new ForbiddenOperationException(
                    "CENTRE_MISMATCH", "You can only decide registrations belonging to your authorised centre.");
        }
        if (regRequest.getUser().getId().equals(preacherId)) {
            throw new ForbiddenOperationException(
                    "SELF_APPROVAL_FORBIDDEN", "You cannot approve or reject your own registration.");
        }
        if (regRequest.getStatus() != RegistrationStatus.PENDING) {
            throw new BusinessConflictException(
                    "REGISTRATION_ALREADY_DECIDED",
                    "This registration has already been resolved with status: " + regRequest.getStatus());
        }

        if (expectedType == RegistrationType.PREACHER) {
            UUID headId = preacher.getCentre().getHeadPreacherId();
            if (headId == null || !headId.equals(preacherId)) {
                throw new ForbiddenOperationException(
                        "HEAD_PREACHER_REQUIRED",
                        "Only the centre's active Head Preacher may approve or reject preacher onboarding.");
            }
        }

        User applicant = regRequest.getUser();
        Instant now = Instant.now();

        if (request.decision() == DecisionType.APPROVE) {
            regRequest.setStatus(RegistrationStatus.APPROVED);
            regRequest.setRejectionReason(null);
            applicant.setAccountStatus(AccountStatus.ACTIVE);
            applicant.setRejectionReason(null);
        } else {
            regRequest.setStatus(RegistrationStatus.REJECTED);
            regRequest.setRejectionReason(request.reason().trim());
            applicant.setAccountStatus(AccountStatus.REJECTED);
            applicant.setRejectionReason(request.reason().trim());
        }

        regRequest.setReviewedAt(now);
        regRequest.setReviewedById(preacher.getId());
        regRequest.setReviewedByType("PREACHER");

        userRepository.save(applicant);
        registrationRepository.save(regRequest);

        auditHistoryRepository.save(new UserAuditHistory(
                applicant.getId(),
                expectedType == RegistrationType.DEVOTEE
                        ? "DEVOTEE_REGISTRATION_" + regRequest.getStatus().name()
                        : "PREACHER_ONBOARDING_" + regRequest.getStatus().name(),
                preacher.getId(),
                preacher.getFullName(),
                "PENDING",
                regRequest.getStatus().name(),
                regRequest.getRejectionReason()
        ));

        return registrationMapper.toStatusResponse(regRequest);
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

    private DevoteeSummaryResponse toDevoteeSummary(User user) {
        return new DevoteeSummaryResponse(
                user.getId(),
                user.getUniqueId(),
                user.getFullName(),
                user.getCentre().getName(),
                user.getGroup() != null ? user.getGroup().getName() : null,
                user.getResidenceStatus().name()
        );
    }
}
