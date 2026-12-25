package com.sadhana.admin.service;

import com.sadhana.admin.dto.AdminAuthResponse;
import com.sadhana.admin.dto.AdminLoginRequest;
import com.sadhana.admin.dto.AdminMfaChallengeResponse;
import com.sadhana.admin.dto.AdminMfaVerifyRequest;
import com.sadhana.admin.dto.AdminProfileResponse;
import com.sadhana.admin.dto.AdminRefreshRequest;
import com.sadhana.admin.entity.AdminAuditLog;
import com.sadhana.admin.entity.AdminRefreshToken;
import com.sadhana.admin.entity.AdminUser;
import com.sadhana.admin.repository.AdminAuditLogRepository;
import com.sadhana.admin.repository.AdminRefreshTokenRepository;
import com.sadhana.admin.repository.AdminUserRepository;
import com.sadhana.admin.security.AdminJwtService;
import com.sadhana.admin.security.AdminPrincipal;
import com.sadhana.admin.security.TotpVerifier;
import com.sadhana.common.exception.AccountLockedException;
import com.sadhana.common.exception.ForbiddenOperationException;
import com.sadhana.common.exception.RateLimitExceededException;
import com.sadhana.common.exception.ResourceNotFoundException;
import com.sadhana.common.exception.UnauthorizedException;
import com.sadhana.common.util.TokenHashUtil;
import lombok.extern.slf4j.Slf4j;
import org.springframework.core.env.Environment;
import org.springframework.core.env.Profiles;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.security.SecureRandom;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.Base64;
import java.util.Deque;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.ConcurrentLinkedDeque;

@Slf4j
@Service
public class AdminAuthServiceImpl implements AdminAuthService {

    private static final int MAX_FAILED_ATTEMPTS = 5;
    private static final long LOCK_MINUTES = 15L;
    private static final int MAX_IP_ATTEMPTS_PER_15M = 20;
    private static final SecureRandom SECURE_RANDOM = new SecureRandom();

    private final AdminUserRepository adminUserRepository;
    private final AdminRefreshTokenRepository refreshTokenRepository;
    private final AdminAuditLogRepository auditLogRepository;
    private final PasswordEncoder passwordEncoder;
    private final TotpVerifier totpVerifier;
    private final AdminJwtService adminJwtService;
    private final AdminAlertService adminAlertService;
    private final Environment environment;

    private final Set<String> usedChallengeJtis = ConcurrentHashMap.newKeySet();
    private final Map<String, Deque<Instant>> ipAttempts = new ConcurrentHashMap<>();

    public AdminAuthServiceImpl(
            AdminUserRepository adminUserRepository,
            AdminRefreshTokenRepository refreshTokenRepository,
            AdminAuditLogRepository auditLogRepository,
            PasswordEncoder passwordEncoder,
            TotpVerifier totpVerifier,
            AdminJwtService adminJwtService,
            AdminAlertService adminAlertService,
            Environment environment
    ) {
        this.adminUserRepository = adminUserRepository;
        this.refreshTokenRepository = refreshTokenRepository;
        this.auditLogRepository = auditLogRepository;
        this.passwordEncoder = passwordEncoder;
        this.totpVerifier = totpVerifier;
        this.adminJwtService = adminJwtService;
        this.adminAlertService = adminAlertService;
        this.environment = environment;
    }

    @Override
    @Transactional(noRollbackFor = {UnauthorizedException.class, AccountLockedException.class, RateLimitExceededException.class})
    public AdminMfaChallengeResponse login(AdminLoginRequest request, String clientIp) {
        checkIpRateLimit(clientIp);
        AdminUser admin = adminUserRepository.findByEmailIgnoreCase(request.email().trim())
                .orElseThrow(() -> new UnauthorizedException("INVALID_CREDENTIALS", "Invalid email or password."));

        if (!admin.isActive()) {
            throw new ForbiddenOperationException("ADMIN_INACTIVE", "Developer account is inactive.");
        }

        Instant now = Instant.now();
        if (admin.getLockedUntil() != null && now.isBefore(admin.getLockedUntil())) {
            throw new AccountLockedException(
                    "ADMIN_ACCOUNT_LOCKED", "Account locked after 5 failed attempts. Try again later.");
        }

        if (!passwordEncoder.matches(request.password(), admin.getPasswordHash())) {
            recordFailure(admin, now, "ADMIN_LOGIN_FAILED", clientIp);
            throw new UnauthorizedException("INVALID_CREDENTIALS", "Invalid email or password.");
        }

        admin.setFailedLoginAttempts(0);
        admin.setLockedUntil(null);
        adminUserRepository.save(admin);

        String challengeToken = adminJwtService.generateChallengeToken(admin.getId(), admin.getEmail());
        return new AdminMfaChallengeResponse(challengeToken, true);
    }

    @Override
    @Transactional(noRollbackFor = {UnauthorizedException.class, AccountLockedException.class, RateLimitExceededException.class})
    public AdminAuthResponse verifyMfa(AdminMfaVerifyRequest request, String clientIp) {
        checkIpRateLimit(clientIp);
        AdminJwtService.ChallengeClaims claims = adminJwtService.parseChallengeToken(request.challengeToken())
                .orElseThrow(() -> new UnauthorizedException(
                        "INVALID_CHALLENGE_TOKEN", "MFA challenge token is invalid or expired."));

        if (!usedChallengeJtis.add(claims.jti())) {
            throw new UnauthorizedException("CHALLENGE_TOKEN_USED", "MFA challenge token has already been used.");
        }

        AdminUser admin = adminUserRepository.findById(claims.adminId())
                .orElseThrow(() -> new UnauthorizedException("ADMIN_NOT_FOUND", "Developer account not found."));

        Instant now = Instant.now();
        if (admin.getLockedUntil() != null && now.isBefore(admin.getLockedUntil())) {
            throw new AccountLockedException(
                    "ADMIN_ACCOUNT_LOCKED", "Account locked after 5 failed attempts. Try again later.");
        }

        boolean devFixedTotp = environment.acceptsProfiles(Profiles.of("dev")) && "123456".equals(request.totpCode());
        if (!devFixedTotp && !totpVerifier.verify(admin.getTotpSecret(), request.totpCode())) {
            recordFailure(admin, now, "ADMIN_MFA_FAILED", clientIp);
            throw new UnauthorizedException("INVALID_TOTP", "Invalid authenticator TOTP code.");
        }

        admin.setFailedLoginAttempts(0);
        admin.setLockedUntil(null);
        admin.setLastLoginAt(now);
        adminUserRepository.save(admin);

        String rawRefresh = generateRefreshToken();
        Instant refreshExp = now.plus(12, ChronoUnit.HOURS);
        refreshTokenRepository.save(new AdminRefreshToken(admin.getId(), TokenHashUtil.sha256Hex(rawRefresh), refreshExp));

        auditLogRepository.save(new AdminAuditLog(
                admin.getId(), admin.getEmail(), "ADMIN_LOGIN", "ADMIN_USER",
                admin.getId(), UUID.randomUUID().toString(), clientIp, null, "TOTP MFA verified"));
        adminAlertService.alertAllAdmins("Admin Login Alert", "Admin " + admin.getEmail() + " logged in from " + clientIp);

        return issueTokens(admin, rawRefresh);
    }

    @Override
    @Transactional
    public AdminAuthResponse refresh(AdminRefreshRequest request) {
        String hash = TokenHashUtil.sha256Hex(request.refreshToken());
        AdminRefreshToken session = refreshTokenRepository.findByTokenHashAndRevokedFalse(hash)
                .orElseThrow(() -> new UnauthorizedException("INVALID_REFRESH_TOKEN", "Refresh token is invalid or revoked."));

        Instant now = Instant.now();
        if (now.isAfter(session.getExpiresAt())) {
            session.setRevoked(true);
            session.setRevokedAt(now);
            refreshTokenRepository.save(session);
            throw new UnauthorizedException("REFRESH_TOKEN_EXPIRED", "Admin refresh token expired.");
        }

        AdminUser admin = adminUserRepository.findById(session.getAdminId())
                .orElseThrow(() -> new UnauthorizedException("ADMIN_NOT_FOUND", "Developer account not found."));
        if (!admin.isActive()) {
            throw new ForbiddenOperationException("ADMIN_INACTIVE", "Developer account is inactive.");
        }

        // Rotate refresh token on refresh
        session.setRevoked(true);
        session.setRevokedAt(now);
        refreshTokenRepository.save(session);

        String newRawRefresh = generateRefreshToken();
        refreshTokenRepository.save(new AdminRefreshToken(
                admin.getId(), TokenHashUtil.sha256Hex(newRawRefresh), now.plus(12, ChronoUnit.HOURS)));

        return issueTokens(admin, newRawRefresh);
    }

    @Override
    @Transactional
    public void logout(AdminRefreshRequest request) {
        String hash = TokenHashUtil.sha256Hex(request.refreshToken());
        refreshTokenRepository.findByTokenHash(hash).ifPresent(t -> {
            if (!t.isRevoked()) {
                t.setRevoked(true);
                t.setRevokedAt(Instant.now());
                refreshTokenRepository.save(t);
                adminUserRepository.findById(t.getAdminId()).ifPresent(admin ->
                        auditLogRepository.save(new AdminAuditLog(
                                admin.getId(), admin.getEmail(), "ADMIN_LOGOUT", "ADMIN_USER",
                                admin.getId(), null, null, null, "Refresh token revoked")));
            }
        });
    }

    @Override
    @Transactional(readOnly = true)
    public AdminProfileResponse getMe(UUID adminId) {
        AdminUser admin = adminUserRepository.findById(adminId)
                .orElseThrow(() -> new ResourceNotFoundException("AdminUser", adminId));
        return new AdminProfileResponse(admin.getId(), admin.getEmail(), admin.getFullName(), admin.isActive());
    }

    private void recordFailure(AdminUser admin, Instant now, String action, String clientIp) {
        int attempts = admin.getFailedLoginAttempts() + 1;
        admin.setFailedLoginAttempts(attempts);
        if (attempts >= MAX_FAILED_ATTEMPTS) {
            admin.setLockedUntil(now.plus(LOCK_MINUTES, ChronoUnit.MINUTES));
        }
        adminUserRepository.save(admin);
        auditLogRepository.save(new AdminAuditLog(
                admin.getId(), admin.getEmail(), action, "ADMIN_USER",
                admin.getId(), UUID.randomUUID().toString(), clientIp, null, "attempts=" + attempts));
    }

    private void checkIpRateLimit(String clientIp) {
        if (clientIp == null || clientIp.isBlank()) return;
        Instant cutoff = Instant.now().minus(15, ChronoUnit.MINUTES);
        Deque<Instant> queue = ipAttempts.computeIfAbsent(clientIp, k -> new ConcurrentLinkedDeque<>());
        synchronized (queue) {
            while (!queue.isEmpty() && queue.peekFirst().isBefore(cutoff)) {
                queue.pollFirst();
            }
            if (queue.size() >= MAX_IP_ATTEMPTS_PER_15M) {
                throw new RateLimitExceededException("Too many admin auth requests from this IP.", 900L);
            }
            queue.addLast(Instant.now());
        }
    }

    private AdminAuthResponse issueTokens(AdminUser admin, String rawRefresh) {
        AdminPrincipal principal = new AdminPrincipal(admin.getId(), admin.getEmail(), admin.getFullName());
        String accessToken = adminJwtService.generateAdminAccessToken(principal);
        Instant expiresAt = Instant.now().plus(15, ChronoUnit.MINUTES);
        return new AdminAuthResponse(accessToken, rawRefresh, "Bearer", expiresAt);
    }

    private String generateRefreshToken() {
        byte[] bytes = new byte[48];
        SECURE_RANDOM.nextBytes(bytes);
        return Base64.getUrlEncoder().withoutPadding().encodeToString(bytes);
    }
}
