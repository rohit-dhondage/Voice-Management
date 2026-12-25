package com.sadhana.registration.service;

import com.sadhana.admin.service.AdminAlertService;
import com.sadhana.auth.entity.OtpPurpose;
import com.sadhana.auth.service.OtpService;
import com.sadhana.centre.dto.CentreSummaryResponse;
import com.sadhana.centre.entity.Centre;
import com.sadhana.centre.repository.CentreRepository;
import com.sadhana.common.exception.BadRequestException;
import com.sadhana.common.exception.BusinessConflictException;
import com.sadhana.common.exception.ForbiddenOperationException;
import com.sadhana.common.exception.ResourceNotFoundException;
import com.sadhana.group.dto.GroupSummaryResponse;
import com.sadhana.group.entity.SadhanaGroup;
import com.sadhana.group.repository.SadhanaGroupRepository;
import com.sadhana.registration.dto.CounsellorSummaryResponse;
import com.sadhana.registration.dto.DevoteeRegistrationRequest;
import com.sadhana.registration.dto.DevoteeRegistrationResubmitRequest;
import com.sadhana.registration.dto.PreacherOnboardingRequest;
import com.sadhana.registration.dto.RegistrationMapper;
import com.sadhana.registration.dto.RegistrationOptionsResponse;
import com.sadhana.registration.dto.RegistrationStatusResponse;
import com.sadhana.registration.entity.RegistrationRequest;
import com.sadhana.registration.entity.RegistrationStatus;
import com.sadhana.registration.entity.RegistrationType;
import com.sadhana.registration.repository.RegistrationRequestRepository;
import com.sadhana.security.AuthenticatedUser;
import com.sadhana.user.dto.AuditHistoryItemResponse;
import com.sadhana.user.dto.UserProfileMapper;
import com.sadhana.user.entity.AccountStatus;
import com.sadhana.user.entity.ResidenceStatus;
import com.sadhana.user.entity.User;
import com.sadhana.user.entity.UserAuditHistory;
import com.sadhana.user.entity.UserRole;
import com.sadhana.user.repository.UserAuditHistoryRepository;
import com.sadhana.user.repository.UserRepository;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.Arrays;
import java.util.List;
import java.util.UUID;

@Service
public class RegistrationServiceImpl implements RegistrationService {

    private final OtpService otpService;
    private final UserRepository userRepository;
    private final CentreRepository centreRepository;
    private final SadhanaGroupRepository groupRepository;
    private final RegistrationRequestRepository registrationRepository;
    private final UserAuditHistoryRepository auditHistoryRepository;
    private final RegistrationMapper registrationMapper;
    private final UserProfileMapper userProfileMapper;
    private final AdminAlertService adminAlertService;

    public RegistrationServiceImpl(
            OtpService otpService,
            UserRepository userRepository,
            CentreRepository centreRepository,
            SadhanaGroupRepository groupRepository,
            RegistrationRequestRepository registrationRepository,
            UserAuditHistoryRepository auditHistoryRepository,
            RegistrationMapper registrationMapper,
            UserProfileMapper userProfileMapper,
            AdminAlertService adminAlertService
    ) {
        this.otpService = otpService;
        this.userRepository = userRepository;
        this.centreRepository = centreRepository;
        this.groupRepository = groupRepository;
        this.registrationRepository = registrationRepository;
        this.auditHistoryRepository = auditHistoryRepository;
        this.registrationMapper = registrationMapper;
        this.userProfileMapper = userProfileMapper;
        this.adminAlertService = adminAlertService;
    }

    @Override
    @Transactional
    public RegistrationStatusResponse registerDevotee(DevoteeRegistrationRequest request) {
        String mobileNumber = otpService.consumeVerificationTokenAndGetMobile(
                request.verificationToken(), OtpPurpose.REGISTRATION);

        if (userRepository.existsByMobileNumber(mobileNumber)) {
            throw new BusinessConflictException(
                    "ALREADY_REGISTERED", "This mobile number is already registered.");
        }

        Centre centre = loadActiveCentre(request.centreId());
        SadhanaGroup group = loadActiveGroup(request.groupId());
        User counsellor = loadActiveCounsellor(request.counsellorId());

        User user = new User();
        user.setUniqueId(centre.allocateNextMemberId());
        user.setFullName(request.fullName().trim());
        user.setEmail(trimToNull(request.email()));
        user.setMobileNumber(mobileNumber);
        user.setRole(UserRole.DEVOTEE);
        user.setCentre(centre);
        user.setGroup(group);
        user.setCounsellor(counsellor);
        user.setResidenceStatus(request.residenceStatus());
        user.setAccountStatus(AccountStatus.PENDING_APPROVAL);
        user.setActiveIm(false);
        user.setProfilePhotoUrl(trimToNull(request.profilePhotoUrl()));

        centreRepository.save(centre);
        User savedUser = userRepository.save(user);

        RegistrationRequest regRequest = createRegistrationRecord(savedUser, centre, RegistrationType.DEVOTEE);
        recordAudit(savedUser, "REGISTRATION_SUBMITTED", null, "PENDING", null);

        return registrationMapper.toStatusResponse(regRequest);
    }

    @Override
    @Transactional
    public RegistrationStatusResponse registerPreacher(PreacherOnboardingRequest request) {
        String mobileNumber = otpService.consumeVerificationTokenAndGetMobile(
                request.verificationToken(), OtpPurpose.REGISTRATION);

        if (userRepository.existsByMobileNumber(mobileNumber)) {
            throw new BusinessConflictException(
                    "ALREADY_REGISTERED", "This mobile number is already registered.");
        }

        Centre centre = loadActiveCentre(request.centreId());

        User user = new User();
        user.setUniqueId(centre.allocateNextMemberId());
        user.setFullName(request.fullName().trim());
        user.setEmail(trimToNull(request.email()));
        user.setMobileNumber(mobileNumber);
        user.setRole(UserRole.PREACHER);
        user.setCentre(centre);
        user.setResidenceStatus(ResidenceStatus.ACTIVE_RESIDENT);
        user.setAccountStatus(AccountStatus.PENDING_APPROVAL);
        user.setActiveIm(false);

        centreRepository.save(centre);
        User savedUser = userRepository.save(user);

        RegistrationRequest regRequest = createRegistrationRecord(savedUser, centre, RegistrationType.PREACHER);
        recordAudit(savedUser, "PREACHER_REGISTRATION_SUBMITTED", null, "PENDING", null);
        if (centre.getHeadPreacherId() == null) {
            adminAlertService.alertAllAdmins(
                    "First Preacher Onboarding Pending",
                    "New first-preacher application for centre " + centre.getCode()
                            + " from " + savedUser.getFullName() + " requires Developer approval.");
        }

        return registrationMapper.toStatusResponse(regRequest);
    }

    @Override
    @Transactional(readOnly = true)
    public RegistrationOptionsResponse getRegistrationOptions() {
        List<CentreSummaryResponse> centres = centreRepository
                .findByActiveTrueOrderByNameAsc(PageRequest.of(0, 100))
                .map(c -> new CentreSummaryResponse(c.getId(), c.getName(), c.getHeadPreacherId() != null))
                .getContent();

        List<GroupSummaryResponse> groups = groupRepository.findByActiveTrueOrderByDisplayOrderAsc()
                .stream()
                .map(g -> new GroupSummaryResponse(g.getId(), g.getName()))
                .toList();

        List<CounsellorSummaryResponse> counsellors = userRepository
                .findByRoleAndAccountStatusOrderByFullNameAsc(
                        UserRole.PREACHER, AccountStatus.ACTIVE, PageRequest.of(0, 100))
                .map(p -> new CounsellorSummaryResponse(
                        p.getId(), p.getFullName(), p.getCentre().getId(), p.getCentre().getName()))
                .getContent();

        List<String> residenceStatuses = Arrays.stream(ResidenceStatus.values())
                .map(Enum::name)
                .toList();

        return new RegistrationOptionsResponse(centres, groups, counsellors, residenceStatuses);
    }

    @Override
    @Transactional(readOnly = true)
    public RegistrationStatusResponse getMyRegistrationStatus(UUID userId) {
        RegistrationRequest request = registrationRepository.findByUserId(userId)
                .orElseThrow(() -> new ResourceNotFoundException("Registration", userId));
        return registrationMapper.toStatusResponse(request);
    }

    @Override
    @Transactional
    public RegistrationStatusResponse resubmitDevoteeRegistration(
            UUID userId, DevoteeRegistrationResubmitRequest request) {
        RegistrationRequest regRequest = registrationRepository.findByUserId(userId)
                .orElseThrow(() -> new ResourceNotFoundException("Registration", userId));

        if (regRequest.getStatus() != RegistrationStatus.REJECTED) {
            throw new BusinessConflictException(
                    "REGISTRATION_NOT_REJECTED",
                    "Only rejected registrations can be resubmitted. Current status: " + regRequest.getStatus());
        }

        Centre centre = loadActiveCentre(request.centreId());
        SadhanaGroup group = loadActiveGroup(request.groupId());
        User counsellor = loadActiveCounsellor(request.counsellorId());

        User user = regRequest.getUser();
        user.setFullName(request.fullName().trim());
        user.setEmail(trimToNull(request.email()));
        user.setCentre(centre);
        user.setGroup(group);
        user.setCounsellor(counsellor);
        user.setResidenceStatus(request.residenceStatus());
        user.setProfilePhotoUrl(trimToNull(request.profilePhotoUrl()));
        user.setAccountStatus(AccountStatus.PENDING_APPROVAL);
        user.setRejectionReason(null);
        userRepository.save(user);

        regRequest.setCentre(centre);
        regRequest.setStatus(RegistrationStatus.PENDING);
        regRequest.setRejectionReason(null);
        regRequest.setSubmittedAt(Instant.now());
        regRequest.setReviewedAt(null);
        regRequest.setReviewedById(null);
        registrationRepository.save(regRequest);

        recordAudit(user, "REGISTRATION_RESUBMITTED", "REJECTED", "PENDING", null);
        return registrationMapper.toStatusResponse(regRequest);
    }

    @Override
    @Transactional(readOnly = true)
    public List<AuditHistoryItemResponse> getRegistrationHistory(UUID registrationId, AuthenticatedUser actor) {
        RegistrationRequest regRequest = registrationRepository.findWithDetailsById(registrationId)
                .orElseThrow(() -> new ResourceNotFoundException("Registration", registrationId));

        boolean isApplicant = regRequest.getUser().getId().equals(actor.userId());
        boolean isCentrePreacher = "PREACHER".equals(actor.role())
                && regRequest.getCentre().getId().equals(actor.centreId());

        if (!isApplicant && !isCentrePreacher) {
            throw new ForbiddenOperationException(
                    "FORBIDDEN", "You do not have permission to view this registration history.");
        }

        return auditHistoryRepository
                .findByUserIdOrderByCreatedAtDesc(regRequest.getUser().getId(), Pageable.unpaged())
                .map(userProfileMapper::toAuditResponse)
                .getContent();
    }

    private RegistrationRequest createRegistrationRecord(User user, Centre centre, RegistrationType type) {
        RegistrationRequest regRequest = new RegistrationRequest();
        regRequest.setUser(user);
        regRequest.setCentre(centre);
        regRequest.setRegistrationType(type);
        regRequest.setStatus(RegistrationStatus.PENDING);
        regRequest.setSubmittedAt(Instant.now());
        return registrationRepository.save(regRequest);
    }

    private Centre loadActiveCentre(UUID centreId) {
        return centreRepository.findByIdAndActiveTrue(centreId)
                .orElseThrow(() -> new ResourceNotFoundException("Centre", centreId));
    }

    private SadhanaGroup loadActiveGroup(UUID groupId) {
        return groupRepository.findByIdAndActiveTrue(groupId)
                .orElseThrow(() -> new ResourceNotFoundException("SadhanaGroup", groupId));
    }

    private User loadActiveCounsellor(UUID counsellorId) {
        User counsellor = userRepository.findWithDetailsById(counsellorId)
                .orElseThrow(() -> new ResourceNotFoundException("Counsellor", counsellorId));
        if (counsellor.getRole() != UserRole.PREACHER || counsellor.getAccountStatus() != AccountStatus.ACTIVE) {
            throw new BadRequestException(
                    "INVALID_COUNSELLOR", "Selected counsellor must be an active registered preacher.");
        }
        return counsellor;
    }

    private void recordAudit(User user, String action, String previousValue, String newValue, String reason) {
        auditHistoryRepository.save(new UserAuditHistory(
                user.getId(),
                action,
                user.getId(),
                user.getFullName(),
                previousValue,
                newValue,
                reason
        ));
    }

    private String trimToNull(String value) {
        if (value == null) {
            return null;
        }
        String trimmed = value.trim();
        return trimmed.isEmpty() ? null : trimmed;
    }
}
