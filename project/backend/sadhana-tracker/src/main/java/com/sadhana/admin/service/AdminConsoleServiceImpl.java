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
import com.sadhana.admin.repository.AdminAuditLogRepository;
import com.sadhana.admin.repository.AppConfigRepository;
import com.sadhana.admin.security.AdminPrincipal;
import com.sadhana.auth.entity.OtpPurpose;
import com.sadhana.auth.entity.RefreshToken;
import com.sadhana.auth.repository.RefreshTokenRepository;
import com.sadhana.auth.service.OtpService;
import com.sadhana.centre.entity.Centre;
import com.sadhana.centre.repository.CentreRepository;
import com.sadhana.common.dto.DecisionType;
import com.sadhana.common.exception.BadRequestException;
import com.sadhana.common.exception.BusinessConflictException;
import com.sadhana.common.exception.ResourceNotFoundException;
import com.sadhana.im.entity.ImAppointmentStatus;
import com.sadhana.im.repository.ImAppointmentRepository;
import com.sadhana.notification.service.NotificationService;
import com.sadhana.registration.entity.RegistrationRequest;
import com.sadhana.registration.entity.RegistrationStatus;
import com.sadhana.registration.entity.RegistrationType;
import com.sadhana.registration.repository.RegistrationRequestRepository;
import com.sadhana.user.dto.UserProfileMapper;
import com.sadhana.user.dto.UserProfileResponse;
import com.sadhana.user.entity.AccountDeletionRequest;
import com.sadhana.user.entity.AccountStatus;
import com.sadhana.user.entity.User;
import com.sadhana.user.entity.UserRole;
import com.sadhana.user.repository.AccountDeletionRequestRepository;
import com.sadhana.user.repository.UserRepository;
import lombok.extern.slf4j.Slf4j;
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

@Slf4j
@Service
public class AdminConsoleServiceImpl implements AdminConsoleService {

    private static final long SLA_DAYS = 7L;

    private final CentreRepository centreRepository;
    private final UserRepository userRepository;
    private final RegistrationRequestRepository registrationRepository;
    private final AccountDeletionRequestRepository deletionRepository;
    private final RefreshTokenRepository refreshTokenRepository;
    private final ImAppointmentRepository imAppointmentRepository;
    private final AppConfigRepository appConfigRepository;
    private final AdminAuditLogRepository auditLogRepository;
    private final OtpService otpService;
    private final NotificationService notificationService;
    private final UserProfileMapper userProfileMapper;

    public AdminConsoleServiceImpl(
            CentreRepository centreRepository,
            UserRepository userRepository,
            RegistrationRequestRepository registrationRepository,
            AccountDeletionRequestRepository deletionRepository,
            RefreshTokenRepository refreshTokenRepository,
            ImAppointmentRepository imAppointmentRepository,
            AppConfigRepository appConfigRepository,
            AdminAuditLogRepository auditLogRepository,
            OtpService otpService,
            NotificationService notificationService,
            UserProfileMapper userProfileMapper
    ) {
        this.centreRepository = centreRepository;
        this.userRepository = userRepository;
        this.registrationRepository = registrationRepository;
        this.deletionRepository = deletionRepository;
        this.refreshTokenRepository = refreshTokenRepository;
        this.imAppointmentRepository = imAppointmentRepository;
        this.appConfigRepository = appConfigRepository;
        this.auditLogRepository = auditLogRepository;
        this.otpService = otpService;
        this.notificationService = notificationService;
        this.userProfileMapper = userProfileMapper;
    }

    @Override
    @Transactional(readOnly = true)
    public List<Centre> listCentres() {
        return centreRepository.findAll();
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
            String type, UUID centreId, Integer olderThanDays, Pageable pageable) {
        List<AdminRequestItemResponse> all = new ArrayList<>();
        Instant now = Instant.now();

        for (RegistrationRequest r : registrationRepository.findAll()) {
            if (r.getStatus() != RegistrationStatus.PENDING) continue;
            if (centreId != null && !r.getCentre().getId().equals(centreId)) continue;
            String reqType = r.getRegistrationType() == RegistrationType.PREACHER
                    ? "PREACHER_ONBOARDING"
                    : "DEVOTEE_REGISTRATION";
            if (type != null && !type.isBlank() && !type.equalsIgnoreCase(reqType)) continue;
            long age = ChronoUnit.DAYS.between(r.getSubmittedAt(), now);
            if (olderThanDays != null && age < olderThanDays) continue;

            boolean noHead = r.getCentre().getHeadPreacherId() == null;
            boolean eligible = noHead || age >= SLA_DAYS;
            String reason = noHead ? "NO_HEAD_PREACHER" : (age >= SLA_DAYS ? "SLA_EXCEEDED" : "EMERGENCY_ONLY");
            all.add(new AdminRequestItemResponse(
                    r.getId(), reqType, r.getUser().getId(), r.getUser().getFullName(),
                    r.getCentre().getId(), r.getStatus().name(), age, eligible, reason, r.getSubmittedAt()));
        }

        if (type == null || type.isBlank() || "ACCOUNT_DELETION".equalsIgnoreCase(type)) {
            for (AccountDeletionRequest d : deletionRepository.findByStatusOrderByCreatedAtAsc("PENDING")) {
                if (centreId != null && !d.getCentreId().equals(centreId)) continue;
                long age = ChronoUnit.DAYS.between(d.getCreatedAt(), now);
                if (olderThanDays != null && age < olderThanDays) continue;
                String name = userRepository.findById(d.getUserId()).map(User::getFullName).orElse(null);
                all.add(new AdminRequestItemResponse(
                        d.getId(), "ACCOUNT_DELETION", d.getUserId(), name,
                        d.getCentreId(), d.getStatus(), age, true, "ADMIN_ONLY", d.getCreatedAt()));
            }
        }

        int start = (int) pageable.getOffset();
        if (start >= all.size()) {
            return new PageImpl<>(List.of(), pageable, all.size());
        }
        int end = Math.min(start + pageable.getPageSize(), all.size());
        return new PageImpl<>(all.subList(start, end), pageable, all.size());
    }

    @Override
    @Transactional(readOnly = true)
    public AdminRequestItemResponse getRequest(String type, UUID id) {
        if ("ACCOUNT_DELETION".equalsIgnoreCase(type)) {
            AccountDeletionRequest d = deletionRepository.findById(id)
                    .orElseThrow(() -> new ResourceNotFoundException("AccountDeletionRequest", id));
            long age = ChronoUnit.DAYS.between(d.getCreatedAt(), Instant.now());
            String name = userRepository.findById(d.getUserId()).map(User::getFullName).orElse(null);
            return new AdminRequestItemResponse(
                    d.getId(), "ACCOUNT_DELETION", d.getUserId(), name,
                    d.getCentreId(), d.getStatus(), age, true, "ADMIN_ONLY", d.getCreatedAt());
        }
        RegistrationRequest r = registrationRepository.findWithDetailsById(id)
                .orElseThrow(() -> new ResourceNotFoundException("RegistrationRequest", id));
        long age = ChronoUnit.DAYS.between(r.getSubmittedAt(), Instant.now());
        String reqType = r.getRegistrationType() == RegistrationType.PREACHER
                ? "PREACHER_ONBOARDING"
                : "DEVOTEE_REGISTRATION";
        boolean noHead = r.getCentre().getHeadPreacherId() == null;
        return new AdminRequestItemResponse(
                r.getId(), reqType, r.getUser().getId(), r.getUser().getFullName(),
                r.getCentre().getId(), r.getStatus().name(), age, noHead || age >= SLA_DAYS,
                noHead ? "NO_HEAD_PREACHER" : "SLA_OR_EMERGENCY", r.getSubmittedAt());
    }

    @Override
    @Transactional
    public AdminRequestItemResponse decideRequest(
            AdminPrincipal admin, String type, UUID id, AdminOverrideDecisionRequest request) {
        if ("ACCOUNT_DELETION".equalsIgnoreCase(type)) {
            AccountDeletionRequest d = deletionRepository.findById(id)
                    .orElseThrow(() -> new ResourceNotFoundException("AccountDeletionRequest", id));
            if (!"PENDING".equals(d.getStatus())) {
                throw new BusinessConflictException("REQUEST_ALREADY_DECIDED", "Deletion request already processed.");
            }
            d.setProcessedByAdminId(admin.adminId());
            d.setProcessedAt(Instant.now());
            if (request.decision() == DecisionType.APPROVE) {
                d.setStatus("APPROVED");
                anonymiseAndDeactivateUser(d.getUserId());
            } else {
                d.setStatus("REJECTED");
            }
            deletionRepository.save(d);
            logAudit(admin, "ACCOUNT_DELETION_" + d.getStatus(), "ACCOUNT_DELETION", id, request.reason(), null);
            return getRequest(type, id);
        }

        RegistrationRequest r = registrationRepository.findWithDetailsById(id)
                .orElseThrow(() -> new ResourceNotFoundException("RegistrationRequest", id));
        if (r.getStatus() != RegistrationStatus.PENDING) {
            throw new BusinessConflictException("REQUEST_ALREADY_DECIDED", "Request has already been decided.");
        }

        long age = ChronoUnit.DAYS.between(r.getSubmittedAt(), Instant.now());
        boolean noApprover = r.getCentre().getHeadPreacherId() == null;
        if (!noApprover && age < SLA_DAYS && !request.emergency()) {
            throw new BusinessConflictException(
                    "OVERRIDE_NOT_ELIGIBLE",
                    "Override requires no active approver, >= 7 days pending, or emergency=true.");
        }

        User applicant = r.getUser();
        Instant now = Instant.now();
        r.setReviewedAt(now);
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
                    && r.getCentre().getHeadPreacherId() == null) {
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
        notificationService.notifyUser(
                applicant.getId(),
                "Registration " + r.getStatus().name(),
                "Your registration was reviewed by the administrator: " + r.getStatus().name(),
                "REGISTRATION_DECISION",
                true);
        logAudit(admin, "OVERRIDE_" + r.getStatus().name(), type, id, request.reason(), "emergency=" + request.emergency());
        log.info("Developer override alert: admin={} type={} id={} decision={}", admin.email(), type, id, request.decision());
        return getRequest(type, id);
    }

    @Override
    @Transactional(readOnly = true)
    public Page<UserProfileResponse> searchUsers(String search, Pageable pageable) {
        String q = search != null && !search.isBlank() ? search.trim().toLowerCase() : null;
        List<UserProfileResponse> matched = userRepository.findAll().stream()
                .filter(u -> q == null
                        || u.getFullName().toLowerCase().contains(q)
                        || u.getUniqueId().toLowerCase().contains(q)
                        || u.getMobileNumber().contains(q))
                .map(userProfileMapper::toProfileResponse)
                .toList();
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
                request.newMobileNumber(), request.verificationToken(), OtpPurpose.MOBILE_CHANGE);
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
        User toCounsellor = userRepository.findWithDetailsById(request.toCounsellorId())
                .orElseThrow(() -> new ResourceNotFoundException("User", request.toCounsellorId()));
        if (toCounsellor.getRole() != UserRole.PREACHER || toCounsellor.getAccountStatus() != AccountStatus.ACTIVE) {
            throw new BadRequestException("INVALID_COUNSELLOR", "Destination counsellor must be an active preacher.");
        }
        List<User> counselees = userRepository.findByCounsellorIdOrderByFullNameAsc(request.fromCounsellorId());
        counselees.forEach(c -> c.setCounsellor(toCounsellor));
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
    public Page<AdminAuditLog> listAuditLogs(Pageable pageable) {
        return auditLogRepository.findAllByOrderByCreatedAtDesc(pageable);
    }

    @Override
    @Transactional(readOnly = true)
    public AdminDashboardResponse getDashboard() {
        Map<String, Long> pendingByType = new LinkedHashMap<>();
        long devoteeReg = 0;
        long preacherReg = 0;
        for (RegistrationRequest r : registrationRepository.findAll()) {
            if (r.getStatus() == RegistrationStatus.PENDING) {
                if (r.getRegistrationType() == RegistrationType.PREACHER) preacherReg++;
                else devoteeReg++;
            }
        }
        long deletions = deletionRepository.findByStatusOrderByCreatedAtAsc("PENDING").size();
        pendingByType.put("DEVOTEE_REGISTRATION", devoteeReg);
        pendingByType.put("PREACHER_ONBOARDING", preacherReg);
        pendingByType.put("ACCOUNT_DELETION", deletions);

        List<Centre> centres = centreRepository.findAll();
        long noHead = centres.stream().filter(c -> c.isActive() && c.getHeadPreacherId() == null).count();
        long noIm = centres.stream()
                .filter(c -> c.isActive() && !imAppointmentRepository.existsByCentreIdAndStatus(
                        c.getId(), ImAppointmentStatus.ACTIVE))
                .count();

        return new AdminDashboardResponse(devoteeReg + preacherReg + deletions, pendingByType, noHead, noIm);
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
        revokeAllRefreshTokens(userId);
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
