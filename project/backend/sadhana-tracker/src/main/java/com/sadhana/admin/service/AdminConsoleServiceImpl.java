package com.sadhana.admin.service;

import com.sadhana.admin.dto.AdminAppConfigUpdateRequest;
import com.sadhana.admin.dto.AdminChangeMobileRequest;
import com.sadhana.admin.dto.AdminCreateCentreRequest;
import com.sadhana.admin.dto.AdminDashboardResponse;
import com.sadhana.admin.dto.AdminOverrideDecisionRequest;
import com.sadhana.admin.dto.AdminReasonRequest;
import com.sadhana.admin.dto.AdminRequestItemResponse;
import com.sadhana.admin.dto.AdminUpdateCentreRequest;
import com.sadhana.admin.dto.AssignHeadPreacherRequest;
import com.sadhana.admin.dto.BulkCounsellorReassignRequest;
import com.sadhana.admin.entity.AdminAuditLog;
import com.sadhana.admin.entity.AppConfigEntity;
import com.sadhana.admin.entity.OverrideSlaConfig;
import com.sadhana.admin.repository.AdminAuditLogRepository;
import com.sadhana.admin.repository.AppConfigRepository;
import com.sadhana.admin.repository.OverrideSlaConfigRepository;
import com.sadhana.admin.security.AdminPrincipal;
import com.sadhana.auth.entity.OtpPurpose;
import com.sadhana.auth.entity.RefreshToken;
import com.sadhana.auth.repository.RefreshTokenRepository;
import com.sadhana.auth.service.OtpService;
import com.sadhana.centre.entity.Centre;
import com.sadhana.centre.entity.CentreTransferRequest;
import com.sadhana.centre.entity.CentreTransferStatus;
import com.sadhana.centre.repository.CentreRepository;
import com.sadhana.centre.repository.CentreTransferRequestRepository;
import com.sadhana.common.dto.DecisionType;
import com.sadhana.common.exception.BadRequestException;
import com.sadhana.common.exception.BusinessConflictException;
import com.sadhana.common.exception.ResourceNotFoundException;
import com.sadhana.counsellor.entity.CounsellorChangeRequest;
import com.sadhana.counsellor.entity.CounsellorChangeStatus;
import com.sadhana.counsellor.repository.CounsellorChangeRequestRepository;
import com.sadhana.im.entity.ImAppointmentStatus;
import com.sadhana.im.repository.ImAppointmentRepository;
import com.sadhana.notification.repository.DeviceFcmTokenRepository;
import com.sadhana.notification.service.NotificationService;
import com.sadhana.registration.entity.RegistrationRequest;
import com.sadhana.registration.entity.RegistrationStatus;
import com.sadhana.registration.entity.RegistrationType;
import com.sadhana.registration.repository.RegistrationRequestRepository;
import com.sadhana.user.dto.UserProfileMapper;
import com.sadhana.user.dto.UserProfileResponse;
import com.sadhana.user.entity.AccountDeletionRequest;
import com.sadhana.user.entity.AccountStatus;
import com.sadhana.user.entity.ResidenceStatus;
import com.sadhana.user.entity.ResidenceStatusChangeRequest;
import com.sadhana.user.entity.ResidenceStatusChangeStatus;
import com.sadhana.user.entity.User;
import com.sadhana.user.entity.UserAuditHistory;
import com.sadhana.user.entity.UserRole;
import com.sadhana.user.repository.AccountDeletionRequestRepository;
import com.sadhana.user.repository.ResidenceStatusChangeRequestRepository;
import com.sadhana.user.repository.UserAuditHistoryRepository;
import com.sadhana.user.repository.UserRepository;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

@Service
public class AdminConsoleServiceImpl implements AdminConsoleService {

    private static final long DEFAULT_SLA_DAYS = 7L;

    private final CentreRepository centreRepository;
    private final UserRepository userRepository;
    private final RegistrationRequestRepository registrationRepository;
    private final CounsellorChangeRequestRepository counsellorChangeRepository;
    private final ResidenceStatusChangeRequestRepository residenceChangeRepository;
    private final CentreTransferRequestRepository centreTransferRepository;
    private final AccountDeletionRequestRepository deletionRepository;
    private final RefreshTokenRepository refreshTokenRepository;
    private final DeviceFcmTokenRepository fcmTokenRepository;
    private final ImAppointmentRepository imAppointmentRepository;
    private final AppConfigRepository appConfigRepository;
    private final OverrideSlaConfigRepository slaConfigRepository;
    private final AdminAuditLogRepository auditLogRepository;
    private final UserAuditHistoryRepository userAuditRepository;
    private final OtpService otpService;
    private final NotificationService notificationService;
    private final AdminAlertService adminAlertService;
    private final UserProfileMapper userProfileMapper;

    public AdminConsoleServiceImpl(
            CentreRepository centreRepository,
            UserRepository userRepository,
            RegistrationRequestRepository registrationRepository,
            CounsellorChangeRequestRepository counsellorChangeRepository,
            ResidenceStatusChangeRequestRepository residenceChangeRepository,
            CentreTransferRequestRepository centreTransferRepository,
            AccountDeletionRequestRepository deletionRepository,
            RefreshTokenRepository refreshTokenRepository,
            DeviceFcmTokenRepository fcmTokenRepository,
            ImAppointmentRepository imAppointmentRepository,
            AppConfigRepository appConfigRepository,
            OverrideSlaConfigRepository slaConfigRepository,
            AdminAuditLogRepository auditLogRepository,
            UserAuditHistoryRepository userAuditRepository,
            OtpService otpService,
            NotificationService notificationService,
            AdminAlertService adminAlertService,
            UserProfileMapper userProfileMapper
    ) {
        this.centreRepository = centreRepository;
        this.userRepository = userRepository;
        this.registrationRepository = registrationRepository;
        this.counsellorChangeRepository = counsellorChangeRepository;
        this.residenceChangeRepository = residenceChangeRepository;
        this.centreTransferRepository = centreTransferRepository;
        this.deletionRepository = deletionRepository;
        this.refreshTokenRepository = refreshTokenRepository;
        this.fcmTokenRepository = fcmTokenRepository;
        this.imAppointmentRepository = imAppointmentRepository;
        this.appConfigRepository = appConfigRepository;
        this.slaConfigRepository = slaConfigRepository;
        this.auditLogRepository = auditLogRepository;
        this.userAuditRepository = userAuditRepository;
        this.otpService = otpService;
        this.notificationService = notificationService;
        this.adminAlertService = adminAlertService;
        this.userProfileMapper = userProfileMapper;
    }

    @Override
    @Transactional(readOnly = true)
    public Page<Centre> listCentres(Pageable pageable) {
        return centreRepository.findAll(pageable);
    }

    @Override
    @Transactional
    public Centre createCentre(AdminPrincipal admin, AdminCreateCentreRequest request) {
        Centre saved = centreRepository.save(new Centre(
                request.code().trim().toUpperCase(),
                request.name().trim(),
                request.city().trim()
        ));
        logAudit(admin, "CENTRE_CREATED", "CENTRE", saved.getId(), null, saved.getCode());
        return saved;
    }

    @Override
    @Transactional
    public Centre updateCentre(AdminPrincipal admin, UUID centreId, AdminUpdateCentreRequest request) {
        Centre centre = centreRepository.findById(centreId)
                .orElseThrow(() -> new ResourceNotFoundException("Centre", centreId));
        if (request.name() != null && !request.name().isBlank()) centre.setName(request.name().trim());
        if (request.city() != null && !request.city().isBlank()) centre.setCity(request.city().trim());
        if (request.active() != null) centre.setActive(request.active());
        Centre saved = centreRepository.save(centre);
        logAudit(admin, "CENTRE_UPDATED", "CENTRE", centreId, null, saved.getName());
        return saved;
    }

    @Override
    @Transactional
    public Centre assignHeadPreacher(
            AdminPrincipal admin, UUID centreId, AssignHeadPreacherRequest request) {
        Centre centre = centreRepository.findById(centreId)
                .orElseThrow(() -> new ResourceNotFoundException("Centre", centreId));
        User preacher = userRepository.findWithDetailsById(request.preacherId())
                .orElseThrow(() -> new ResourceNotFoundException("User", request.preacherId()));
        if (preacher.getRole() != UserRole.PREACHER || preacher.getAccountStatus() != AccountStatus.ACTIVE) {
            throw new BadRequestException("INVALID_HEAD_PREACHER", "Target user must be an active preacher.");
        }
        if (!preacher.getCentre().getId().equals(centreId)) {
            throw new BadRequestException("CENTRE_MISMATCH", "Head preacher must belong to this centre.");
        }
        centre.setHeadPreacherId(preacher.getId());
        Centre saved = centreRepository.save(centre);
        logAudit(admin, "HEAD_PREACHER_ASSIGNED", "CENTRE", centreId, request.reason(), preacher.getUniqueId());
        return saved;
    }

    @Override
    @Transactional(readOnly = true)
    public Page<AdminRequestItemResponse> listRequests(
            String type, String status, UUID centreId, Integer olderThanDays, Pageable pageable) {
        List<AdminRequestItemResponse> all = new ArrayList<>();
        String targetStatus = status != null && !status.isBlank() ? status.trim().toUpperCase() : "PENDING";

        for (RegistrationRequest r : registrationRepository.findAll()) {
            if (!r.getStatus().name().equalsIgnoreCase(targetStatus)) continue;
            if (centreId != null && !r.getCentre().getId().equals(centreId)) continue;
            String reqType = r.getRegistrationType() == RegistrationType.PREACHER
                    ? "PREACHER_ONBOARDING" : "DEVOTEE_REGISTRATION";
            if (matchesFilter(type, reqType)) {
                AdminRequestItemResponse item = mapRegistration(r, reqType);
                if (olderThanDays == null || item.ageDays() >= olderThanDays) all.add(item);
            }
        }
        if (matchesFilter(type, "COUNSELLOR_CHANGE")) {
            for (CounsellorChangeRequest c : counsellorChangeRepository.findAll()) {
                if (!c.getStatus().name().equalsIgnoreCase(targetStatus)) continue;
                if (centreId != null && !c.getDevotee().getCentre().getId().equals(centreId)) continue;
                AdminRequestItemResponse item = mapCounsellorChange(c);
                if (olderThanDays == null || item.ageDays() >= olderThanDays) all.add(item);
            }
        }
        if (matchesFilter(type, "RESIDENCE_STATUS_CHANGE")) {
            for (ResidenceStatusChangeRequest r : residenceChangeRepository.findAll()) {
                if (!r.getStatus().name().equalsIgnoreCase(targetStatus)) continue;
                if (centreId != null && !r.getUser().getCentre().getId().equals(centreId)) continue;
                AdminRequestItemResponse item = mapResidenceChange(r);
                if (olderThanDays == null || item.ageDays() >= olderThanDays) all.add(item);
            }
        }
        if (matchesFilter(type, "CENTRE_TRANSFER")) {
            for (CentreTransferRequest t : centreTransferRepository.findAll()) {
                boolean isPending = t.getStatus() == CentreTransferStatus.PENDING_CURRENT_COUNSELLOR
                        || t.getStatus() == CentreTransferStatus.PENDING_DESTINATION_PREACHER;
                if ("PENDING".equals(targetStatus) && !isPending) continue;
                if (!"PENDING".equals(targetStatus) && !t.getStatus().name().equalsIgnoreCase(targetStatus)) continue;
                if (centreId != null && !t.getSourceCentre().getId().equals(centreId)) continue;
                AdminRequestItemResponse item = mapCentreTransfer(t);
                if (olderThanDays == null || item.ageDays() >= olderThanDays) all.add(item);
            }
        }
        if (matchesFilter(type, "ACCOUNT_DELETION")) {
            for (AccountDeletionRequest d : deletionRepository.findAll()) {
                if (!d.getStatus().equalsIgnoreCase(targetStatus)) continue;
                if (centreId != null && !d.getCentreId().equals(centreId)) continue;
                AdminRequestItemResponse item = mapDeletion(d);
                if (olderThanDays == null || item.ageDays() >= olderThanDays) all.add(item);
            }
        }

        if (pageable == null || pageable.isUnpaged()) {
            return new PageImpl<>(all);
        }
        int start = (int) pageable.getOffset();
        if (start >= all.size()) return new PageImpl<>(List.of(), pageable, all.size());
        int end = Math.min(start + pageable.getPageSize(), all.size());
        return new PageImpl<>(all.subList(start, end), pageable, all.size());
    }

    @Override
    @Transactional(readOnly = true)
    public AdminRequestItemResponse getRequest(String type, UUID id) {
        return switch (type.toUpperCase()) {
            case "DEVOTEE_REGISTRATION", "PREACHER_ONBOARDING" -> {
                RegistrationRequest r = registrationRepository.findWithDetailsById(id)
                        .orElseThrow(() -> new ResourceNotFoundException("RegistrationRequest", id));
                yield mapRegistration(r, type.toUpperCase());
            }
            case "COUNSELLOR_CHANGE" -> {
                CounsellorChangeRequest c = counsellorChangeRepository.findWithDetailsById(id)
                        .orElseThrow(() -> new ResourceNotFoundException("CounsellorChangeRequest", id));
                yield mapCounsellorChange(c);
            }
            case "RESIDENCE_STATUS_CHANGE" -> {
                ResidenceStatusChangeRequest r = residenceChangeRepository.findWithUserById(id)
                        .orElseThrow(() -> new ResourceNotFoundException("ResidenceStatusChangeRequest", id));
                yield mapResidenceChange(r);
            }
            case "CENTRE_TRANSFER" -> {
                CentreTransferRequest t = centreTransferRepository.findWithDetailsById(id)
                        .orElseThrow(() -> new ResourceNotFoundException("CentreTransferRequest", id));
                yield mapCentreTransfer(t);
            }
            case "ACCOUNT_DELETION" -> {
                AccountDeletionRequest d = deletionRepository.findById(id)
                        .orElseThrow(() -> new ResourceNotFoundException("AccountDeletionRequest", id));
                yield mapDeletion(d);
            }
            default -> throw new BadRequestException("UNSUPPORTED_REQUEST_TYPE", "Unsupported request type: " + type);
        };
    }

    @Override
    @Transactional
    public AdminRequestItemResponse decideRequest(
            AdminPrincipal admin, String type, UUID id, AdminOverrideDecisionRequest request) {
        String normalizedType = type.toUpperCase();
        AdminRequestItemResponse current = getRequest(normalizedType, id);
        if (!"PENDING".equals(current.status()) && !current.status().startsWith("PENDING_")) {
            throw new BusinessConflictException("REQUEST_ALREADY_DECIDED", "Request has already been decided.");
        }
        if (!current.overrideEligibility().eligible() && !request.emergency()) {
            throw new BusinessConflictException(
                    "OVERRIDE_NOT_ELIGIBLE",
                    "Override requires no active approver, SLA exceeded, or emergency=true.");
        }
        String appliedRule = current.overrideEligibility().eligible()
                ? current.overrideEligibility().reason()
                : "EMERGENCY_OVERRIDE";

        switch (normalizedType) {
            case "ACCOUNT_DELETION" -> {
                AccountDeletionRequest d = deletionRepository.findById(id).orElseThrow();
                d.setProcessedByAdminId(admin.adminId());
                d.setProcessedAt(Instant.now());
                d.setStatus(request.decision() == DecisionType.APPROVE ? "APPROVED" : "REJECTED");
                if (request.decision() == DecisionType.APPROVE) {
                    anonymiseAndDeactivateUser(d.getUserId());
                }
                deletionRepository.save(d);
            }
            case "DEVOTEE_REGISTRATION", "PREACHER_ONBOARDING" -> {
                RegistrationRequest r = registrationRepository.findWithDetailsById(id).orElseThrow();
                User applicant = r.getUser();
                r.setReviewedAt(Instant.now());
                r.setReviewedById(admin.adminId());
                r.setReviewedByType("DEVELOPER");
                r.setOverrideReason(request.reason().trim());
                r.setEmergencyOverride(request.emergency());
                if (request.decision() == DecisionType.APPROVE) {
                    r.setStatus(RegistrationStatus.APPROVED);
                    r.setRejectionReason(null);
                    applicant.setAccountStatus(AccountStatus.ACTIVE);
                    applicant.setRejectionReason(null);
                    if (r.getRegistrationType() == RegistrationType.PREACHER
                            && !hasActiveHead(r.getCentre())) {
                        r.getCentre().setHeadPreacherId(applicant.getId());
                        centreRepository.save(r.getCentre());
                    }
                } else {
                    r.setStatus(RegistrationStatus.REJECTED);
                    r.setRejectionReason(request.reason().trim());
                    applicant.setAccountStatus(AccountStatus.REJECTED);
                    applicant.setRejectionReason(request.reason().trim());
                }
                userRepository.save(applicant);
                registrationRepository.save(r);
                notifyOverrideParties(applicant.getId(), current.overrideEligibility().currentApprovers(),
                        normalizedType, r.getStatus().name(), request.reason().trim());
            }
            case "COUNSELLOR_CHANGE" -> {
                CounsellorChangeRequest c = counsellorChangeRepository.findWithDetailsById(id).orElseThrow();
                c.setReviewedAt(Instant.now());
                if (request.decision() == DecisionType.APPROVE) {
                    c.setStatus(CounsellorChangeStatus.APPROVED);
                    c.getDevotee().setCounsellor(c.getRequestedCounsellor());
                    userRepository.save(c.getDevotee());
                } else {
                    c.setStatus(CounsellorChangeStatus.REJECTED);
                    c.setDecisionReason(request.reason().trim());
                }
                counsellorChangeRepository.save(c);
                notifyOverrideParties(c.getDevotee().getId(), current.overrideEligibility().currentApprovers(),
                        normalizedType, c.getStatus().name(), request.reason().trim());
            }
            case "RESIDENCE_STATUS_CHANGE" -> {
                ResidenceStatusChangeRequest r = residenceChangeRepository.findWithUserById(id).orElseThrow();
                r.setReviewedAt(Instant.now());
                r.setReviewedById(admin.adminId());
                if (request.decision() == DecisionType.APPROVE) {
                    r.setStatus(ResidenceStatusChangeStatus.APPROVED);
                    r.getUser().setResidenceStatus(r.getRequestedStatus());
                    userRepository.save(r.getUser());
                } else {
                    r.setStatus(ResidenceStatusChangeStatus.REJECTED);
                    r.setDecisionReason(request.reason().trim());
                }
                residenceChangeRepository.save(r);
                notifyOverrideParties(r.getUser().getId(), current.overrideEligibility().currentApprovers(),
                        normalizedType, r.getStatus().name(), request.reason().trim());
            }
            case "CENTRE_TRANSFER" -> {
                CentreTransferRequest t = centreTransferRepository.findWithDetailsById(id).orElseThrow();
                if (request.decision() == DecisionType.APPROVE) {
                    t.setStatus(CentreTransferStatus.APPROVED);
                    t.getUser().setCentre(t.getDestinationCentre());
                    userRepository.save(t.getUser());
                } else {
                    t.setStatus(CentreTransferStatus.REJECTED);
                }
                centreTransferRepository.save(t);
                notifyOverrideParties(t.getUser().getId(), current.overrideEligibility().currentApprovers(),
                        normalizedType, t.getStatus().name(), request.reason().trim());
            }
            default -> throw new BadRequestException("UNSUPPORTED_REQUEST_TYPE", "Unsupported type: " + type);
        }

        logAudit(admin, "OVERRIDE_" + request.decision().name(), normalizedType, id,
                request.reason(), "rule=" + appliedRule + ",emergency=" + request.emergency());
        adminAlertService.alertAllAdmins(
                "Developer Override Executed",
                admin.email() + " decided " + normalizedType + " (" + id + "): " + request.decision() + " [" + appliedRule + "]");
        return getRequest(normalizedType, id);
    }

    @Override
    @Transactional(readOnly = true)
    public Page<UserProfileResponse> searchUsers(
            String search, String role, String status, UUID centreId, Pageable pageable) {
        String q = search != null && !search.isBlank() ? search.trim().toLowerCase() : null;
        List<UserProfileResponse> matched = userRepository.findAll().stream()
                .filter(u -> role == null || role.isBlank() || u.getRole().name().equalsIgnoreCase(role.trim()))
                .filter(u -> status == null || status.isBlank() || u.getAccountStatus().name().equalsIgnoreCase(status.trim()))
                .filter(u -> centreId == null || u.getCentre().getId().equals(centreId))
                .filter(u -> q == null
                        || u.getFullName().toLowerCase().contains(q)
                        || u.getUniqueId().toLowerCase().contains(q)
                        || u.getMobileNumber().contains(q))
                .map(userProfileMapper::toProfileResponse)
                .toList();
        if (pageable == null || pageable.isUnpaged()) {
            return new PageImpl<>(matched);
        }
        int start = (int) pageable.getOffset();
        if (start >= matched.size()) return new PageImpl<>(List.of(), pageable, matched.size());
        int end = Math.min(start + pageable.getPageSize(), matched.size());
        return new PageImpl<>(matched.subList(start, end), pageable, matched.size());
    }

    @Override
    @Transactional(readOnly = true)
    public UserProfileResponse getUser(UUID userId) {
        User u = userRepository.findWithDetailsById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User", userId));
        return userProfileMapper.toProfileResponse(u);
    }

    @Override
    @Transactional
    public UserProfileResponse suspendUser(AdminPrincipal admin, UUID userId, AdminReasonRequest request) {
        User u = userRepository.findWithDetailsById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User", userId));
        u.setAccountStatus(AccountStatus.SUSPENDED);
        userRepository.save(u);
        clearHeadPreacherIfTarget(u);
        revokeAllRefreshTokens(userId);
        logAudit(admin, "USER_SUSPENDED", "USER", userId, request.reason(), u.getUniqueId());
        return userProfileMapper.toProfileResponse(u);
    }

    @Override
    @Transactional
    public UserProfileResponse reactivateUser(AdminPrincipal admin, UUID userId, AdminReasonRequest request) {
        User u = userRepository.findWithDetailsById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User", userId));
        u.setAccountStatus(AccountStatus.ACTIVE);
        userRepository.save(u);
        logAudit(admin, "USER_REACTIVATED", "USER", userId, request.reason(), u.getUniqueId());
        return userProfileMapper.toProfileResponse(u);
    }

    @Override
    @Transactional
    public UserProfileResponse deactivateUser(AdminPrincipal admin, UUID userId, AdminReasonRequest request) {
        User u = anonymiseAndDeactivateUser(userId);
        logAudit(admin, "USER_DEACTIVATED", "USER", userId, request.reason(), u.getUniqueId());
        return userProfileMapper.toProfileResponse(u);
    }

    @Override
    @Transactional
    public void forceLogout(AdminPrincipal admin, UUID userId) {
        revokeAllRefreshTokens(userId);
        logAudit(admin, "USER_FORCE_LOGOUT", "USER", userId, null, "Revoked all refresh tokens");
    }

    @Override
    @Transactional
    public UserProfileResponse changeMobile(
            AdminPrincipal admin, UUID userId, AdminChangeMobileRequest request) {
        User u = userRepository.findWithDetailsById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User", userId));
        if (userRepository.existsByMobileNumber(request.newMobileNumber())) {
            throw new BusinessConflictException("ALREADY_REGISTERED", "New mobile number is already registered.");
        }
        otpService.consumeVerificationToken(
                request.newMobileNumber(), request.verificationToken(), OtpPurpose.ADMIN_CHANGE_MOBILE);
        String prev = u.getMobileNumber();
        u.setMobileNumber(request.newMobileNumber());
        userRepository.save(u);
        revokeAllRefreshTokens(userId);
        logAudit(admin, "MOBILE_CHANGED_BY_ADMIN", "USER", userId, request.reason(), prev + " -> " + request.newMobileNumber());
        return userProfileMapper.toProfileResponse(u);
    }

    @Override
    @Transactional
    public UserProfileResponse promoteToPreacher(
            AdminPrincipal admin, UUID userId, AdminReasonRequest request) {
        User u = userRepository.findWithDetailsById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User", userId));
        if (u.isActiveIm()) {
            throw new BusinessConflictException("IM_CANNOT_BE_PREACHER", "An active IM cannot become a preacher.");
        }
        u.setRole(UserRole.PREACHER);
        userRepository.save(u);
        logAudit(admin, "PROMOTED_TO_PREACHER", "USER", userId, request.reason(), u.getUniqueId());
        return userProfileMapper.toProfileResponse(u);
    }

    @Override
    @Transactional
    public int bulkReassignCounsellees(AdminPrincipal admin, BulkCounsellorReassignRequest request) {
        User fromCounsellor = userRepository.findWithDetailsById(request.fromCounsellorId())
                .orElseThrow(() -> new ResourceNotFoundException("User", request.fromCounsellorId()));
        User toCounsellor = userRepository.findWithDetailsById(request.toCounsellorId())
                .orElseThrow(() -> new ResourceNotFoundException("User", request.toCounsellorId()));
        if (toCounsellor.getRole() != UserRole.PREACHER || toCounsellor.getAccountStatus() != AccountStatus.ACTIVE) {
            throw new BadRequestException("INVALID_COUNSELLOR", "Destination counsellor must be an active preacher.");
        }
        List<User> counselees = userRepository.findByCounsellorIdOrderByFullNameAsc(request.fromCounsellorId());
        for (User c : counselees) {
            c.setCounsellor(toCounsellor);
            userAuditRepository.save(new UserAuditHistory(
                    c.getId(), "COUNSELLOR_REASSIGNED_BY_ADMIN", admin.adminId(), admin.fullName(), "DEVELOPER",
                    fromCounsellor.getFullName(), toCounsellor.getFullName(), request.reason()));
            notificationService.notifyUser(
                    c.getId(),
                    "Counsellor Reassigned",
                    "Your counsellor has been updated to " + toCounsellor.getFullName() + ".",
                    "COUNSELLOR_CHANGED",
                    true);
        }
        userRepository.saveAll(counselees);
        logAudit(admin, "BULK_COUNSELLOR_REASSIGNMENT", "USER", request.fromCounsellorId(),
                request.reason(), "count=" + counselees.size() + " -> " + toCounsellor.getUniqueId());
        return counselees.size();
    }

    @Override
    @Transactional(readOnly = true)
    public AppConfigEntity getAppConfig() {
        return appConfigRepository.findByConfigKey("GLOBAL").orElseGet(AppConfigEntity::new);
    }

    @Override
    @Transactional
    public AppConfigEntity updateAppConfig(AdminPrincipal admin, AdminAppConfigUpdateRequest request) {
        AppConfigEntity cfg = appConfigRepository.findByConfigKey("GLOBAL").orElseGet(AppConfigEntity::new);
        cfg.setConfigKey("GLOBAL");
        cfg.setMinimumAppVersion(request.minimumAppVersion().trim());
        cfg.setMaintenanceMode(Boolean.TRUE.equals(request.maintenanceMode()));
        cfg.setMaintenanceMessage(request.maintenanceMessage());
        AppConfigEntity saved = appConfigRepository.save(cfg);
        logAudit(admin, "APP_CONFIG_UPDATED", "APP_CONFIG", saved.getId(), null,
                "minVer=" + saved.getMinimumAppVersion() + ", maintenance=" + saved.isMaintenanceMode());
        return saved;
    }

    @Override
    @Transactional(readOnly = true)
    public Page<AdminAuditLog> listAuditLogs(
            String actor, String action, String entityType, Instant from, Instant to, Pageable pageable) {
        List<AdminAuditLog> filtered = auditLogRepository.findAllByOrderByCreatedAtDesc(Pageable.unpaged())
                .getContent().stream()
                .filter(a -> actor == null || actor.isBlank() || a.getAdminEmail().equalsIgnoreCase(actor.trim()))
                .filter(a -> action == null || action.isBlank() || a.getAction().equalsIgnoreCase(action.trim()))
                .filter(a -> entityType == null || entityType.isBlank() || a.getEntityType().equalsIgnoreCase(entityType.trim()))
                .filter(a -> from == null || !a.getCreatedAt().isBefore(from))
                .filter(a -> to == null || !a.getCreatedAt().isAfter(to))
                .toList();
        if (pageable == null || pageable.isUnpaged()) {
            return new PageImpl<>(filtered);
        }
        int start = (int) pageable.getOffset();
        if (start >= filtered.size()) return new PageImpl<>(List.of(), pageable, filtered.size());
        int end = Math.min(start + pageable.getPageSize(), filtered.size());
        return new PageImpl<>(filtered.subList(start, end), pageable, filtered.size());
    }

    @Override
    @Transactional(readOnly = true)
    public AdminDashboardResponse getDashboard() {
        List<AdminRequestItemResponse> pending = listRequests(null, "PENDING", null, null, Pageable.unpaged()).getContent();
        Map<String, Long> pendingByType = new LinkedHashMap<>();
        long under3 = 0, mid = 0, over7 = 0;
        for (AdminRequestItemResponse item : pending) {
            pendingByType.merge(item.requestType(), 1L, Long::sum);
            if (item.ageDays() < 3) under3++;
            else if (item.ageDays() < 7) mid++;
            else over7++;
        }

        List<Centre> centres = centreRepository.findAll();
        long noHead = centres.stream().filter(c -> c.isActive() && !hasActiveHead(c)).count();
        long noIm = centres.stream()
                .filter(c -> c.isActive() && !imAppointmentRepository.existsByCentreIdAndStatus(
                        c.getId(), ImAppointmentStatus.ACTIVE))
                .count();

        List<AdminDashboardResponse.ScheduledJobStatus> jobs = List.of(
                new AdminDashboardResponse.ScheduledJobStatus(
                        "SadhanaWeeklyLockScheduler", "OK", Instant.now(), "Timestamp-backed lock active"));

        return new AdminDashboardResponse(
                pending.size(), pendingByType,
                new AdminDashboardResponse.AgeBucketCounts(under3, mid, over7),
                noHead, noIm, jobs);
    }

    private AdminRequestItemResponse mapRegistration(RegistrationRequest r, String reqType) {
        long age = ChronoUnit.DAYS.between(r.getSubmittedAt(), Instant.now());
        long sla = getSlaDays(reqType);
        boolean noApprover = r.getRegistrationType() == RegistrationType.PREACHER
                ? !hasActiveHead(r.getCentre())
                : userRepository.findByCentreIdAndRoleOrderByFullNameAsc(r.getCentre().getId(), UserRole.PREACHER)
                        .stream().noneMatch(u -> u.getAccountStatus() == AccountStatus.ACTIVE);
        List<String> approvers = noApprover ? List.of() : List.of("CENTRE_PREACHER");
        return buildItem(r.getId(), reqType, r.getUser().getId(), r.getUser().getFullName(),
                r.getCentre().getId(), r.getStatus().name(), age, sla, noApprover, approvers, r.getSubmittedAt());
    }

    private AdminRequestItemResponse mapCounsellorChange(CounsellorChangeRequest c) {
        long age = ChronoUnit.DAYS.between(c.getCreatedAt(), Instant.now());
        long sla = getSlaDays("COUNSELLOR_CHANGE");
        boolean noApprover = c.getCurrentCounsellor().getAccountStatus() != AccountStatus.ACTIVE;
        List<String> approvers = noApprover ? List.of() : List.of(c.getCurrentCounsellor().getId().toString());
        return buildItem(c.getId(), "COUNSELLOR_CHANGE", c.getDevotee().getId(), c.getDevotee().getFullName(),
                c.getDevotee().getCentre().getId(), c.getStatus().name(), age, sla, noApprover, approvers, c.getCreatedAt());
    }

    private AdminRequestItemResponse mapResidenceChange(ResidenceStatusChangeRequest r) {
        long age = ChronoUnit.DAYS.between(r.getCreatedAt(), Instant.now());
        long sla = getSlaDays("RESIDENCE_STATUS_CHANGE");
        User counsellor = userRepository.findById(r.getCounsellorId()).orElse(null);
        boolean noApprover = counsellor == null || counsellor.getAccountStatus() != AccountStatus.ACTIVE;
        List<String> approvers = noApprover ? List.of() : List.of(r.getCounsellorId().toString());
        return buildItem(r.getId(), "RESIDENCE_STATUS_CHANGE", r.getUser().getId(), r.getUser().getFullName(),
                r.getUser().getCentre().getId(), r.getStatus().name(), age, sla, noApprover, approvers, r.getCreatedAt());
    }

    private AdminRequestItemResponse mapCentreTransfer(CentreTransferRequest t) {
        long age = ChronoUnit.DAYS.between(t.getCreatedAt(), Instant.now());
        long sla = getSlaDays("CENTRE_TRANSFER");
        return buildItem(t.getId(), "CENTRE_TRANSFER", t.getUser().getId(), t.getUser().getFullName(),
                t.getSourceCentre().getId(), t.getStatus().name(), age, sla, false, List.of("CENTRE_PREACHER"), t.getCreatedAt());
    }

    private AdminRequestItemResponse mapDeletion(AccountDeletionRequest d) {
        long age = ChronoUnit.DAYS.between(d.getCreatedAt(), Instant.now());
        String name = userRepository.findById(d.getUserId()).map(User::getFullName).orElse(null);
        return new AdminRequestItemResponse(
                d.getId(), "ACCOUNT_DELETION", d.getUserId(), name, d.getCentreId(), d.getStatus(), age,
                new AdminRequestItemResponse.OverrideEligibility(true, "NO_ELIGIBLE_APPROVER", age, 0L, List.of()),
                d.getCreatedAt());
    }

    private AdminRequestItemResponse buildItem(
            UUID id, String type, UUID userId, String userName, UUID centreId, String status,
            long age, long sla, boolean noApprover, List<String> approvers, Instant createdAt) {
        boolean eligible = noApprover || age >= sla;
        String reason = noApprover ? "NO_ELIGIBLE_APPROVER" : (age >= sla ? "SLA_EXCEEDED" : "EMERGENCY_ONLY");
        return new AdminRequestItemResponse(
                id, type, userId, userName, centreId, status, age,
                new AdminRequestItemResponse.OverrideEligibility(eligible, reason, age, sla, approvers),
                createdAt);
    }

    private long getSlaDays(String requestType) {
        return slaConfigRepository.findByRequestType(requestType)
                .map(OverrideSlaConfig::getSlaDays)
                .orElse(DEFAULT_SLA_DAYS);
    }

    private boolean hasActiveHead(Centre c) {
        if (c.getHeadPreacherId() == null) return false;
        return userRepository.findById(c.getHeadPreacherId())
                .map(u -> u.getAccountStatus() == AccountStatus.ACTIVE)
                .orElse(false);
    }

    private void clearHeadPreacherIfTarget(User u) {
        if (u.getRole() == UserRole.PREACHER
                && u.getCentre().getHeadPreacherId() != null
                && u.getCentre().getHeadPreacherId().equals(u.getId())) {
            u.getCentre().setHeadPreacherId(null);
            centreRepository.save(u.getCentre());
        }
    }

    private void notifyOverrideParties(
            UUID applicantId, List<String> approvers, String type, String outcome, String reason) {
        notificationService.notifyUser(
                applicantId, "Request " + outcome,
                "Your " + type + " request was decided by Administrator: " + outcome + ". Reason: " + reason,
                "ADMIN_OVERRIDE", true);
        for (String a : approvers) {
            try {
                notificationService.notifyUser(
                        UUID.fromString(a), "Request Overridden by Administrator",
                        "A pending " + type + " request in your queue was decided by Administrator (" + outcome + ").",
                        "ADMIN_OVERRIDE", true);
            } catch (IllegalArgumentException ignored) {
            }
        }
    }

    private boolean matchesFilter(String filter, String actual) {
        return filter == null || filter.isBlank() || filter.equalsIgnoreCase(actual);
    }

    private User anonymiseAndDeactivateUser(UUID userId) {
        User u = userRepository.findWithDetailsById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User", userId));
        u.setAccountStatus(AccountStatus.DEACTIVATED);
        u.setFullName("Deleted User (" + u.getUniqueId() + ")");
        u.setEmail(null);
        u.setProfilePhotoUrl(null);
        u.setMobileNumber("+00" + userId.toString().replace("-", "").substring(0, 12));
        userRepository.save(u);
        clearHeadPreacherIfTarget(u);
        revokeAllRefreshTokens(userId);
        fcmTokenRepository.deleteByUserId(userId);
        return u;
    }

    private void revokeAllRefreshTokens(UUID userId) {
        Instant now = Instant.now();
        List<RefreshToken> active = refreshTokenRepository.findByUserIdAndRevokedFalse(userId);
        if (!active.isEmpty()) {
            active.forEach(t -> t.revoke(now));
            refreshTokenRepository.saveAll(active);
        }
    }

    private void logAudit(
            AdminPrincipal admin, String action, String entityType, UUID entityId, String reason, String details) {
        auditLogRepository.save(new AdminAuditLog(
                admin.adminId(), admin.email(), action, entityType, entityId, reason, details));
    }
}
