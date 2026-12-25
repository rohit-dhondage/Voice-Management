package com.sadhana.auth.service;

import com.sadhana.auth.dto.AuthResponse;
import com.sadhana.auth.dto.LoginRequest;
import com.sadhana.auth.dto.LogoutRequest;
import com.sadhana.auth.dto.RefreshTokenRequest;
import com.sadhana.auth.entity.OtpPurpose;
import com.sadhana.auth.entity.RefreshToken;
import com.sadhana.auth.repository.RefreshTokenRepository;
import com.sadhana.common.exception.ForbiddenOperationException;
import com.sadhana.common.exception.UnauthorizedException;
import com.sadhana.common.util.TokenHashUtil;
import com.sadhana.security.AuthenticatedUser;
import com.sadhana.security.JwtTokenProvider;
import com.sadhana.user.entity.AccountStatus;
import com.sadhana.user.entity.User;
import com.sadhana.user.repository.UserRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.security.SecureRandom;
import java.time.Instant;
import java.util.Base64;

@Service
public class AuthServiceImpl implements AuthService {

    private static final SecureRandom SECURE_RANDOM = new SecureRandom();

    private final OtpService otpService;
    private final UserRepository userRepository;
    private final RefreshTokenRepository refreshTokenRepository;
    private final JwtTokenProvider jwtTokenProvider;

    public AuthServiceImpl(
            OtpService otpService,
            UserRepository userRepository,
            RefreshTokenRepository refreshTokenRepository,
            JwtTokenProvider jwtTokenProvider
    ) {
        this.otpService = otpService;
        this.userRepository = userRepository;
        this.refreshTokenRepository = refreshTokenRepository;
        this.jwtTokenProvider = jwtTokenProvider;
    }

    @Override
    @Transactional
    public AuthResponse login(LoginRequest request) {
        otpService.consumeVerificationToken(
                request.mobileNumber(), request.verificationToken(), OtpPurpose.LOGIN);

        User user = userRepository.findByMobileNumber(request.mobileNumber())
                .orElseThrow(() -> new UnauthorizedException(
                        "USER_NOT_FOUND", "No registered account found for this mobile number."));

        ensureAccountCanLogin(user);

        String rawRefreshToken = generateRefreshToken();
        refreshTokenRepository.save(new RefreshToken(user.getId(), TokenHashUtil.sha256Hex(rawRefreshToken)));

        return issueAccessToken(user, rawRefreshToken);
    }

    @Override
    @Transactional
    public AuthResponse refresh(RefreshTokenRequest request) {
        String hash = TokenHashUtil.sha256Hex(request.refreshToken());
        RefreshToken session = refreshTokenRepository.findByTokenHashAndRevokedFalse(hash)
                .orElseThrow(() -> new UnauthorizedException(
                        "INVALID_REFRESH_TOKEN", "Refresh token is invalid or has been revoked."));

        Instant now = Instant.now();
        if (session.getExpiresAt() != null && now.isAfter(session.getExpiresAt())) {
            session.revoke(now);
            refreshTokenRepository.save(session);
            throw new UnauthorizedException(
                    "REFRESH_TOKEN_EXPIRED", "Refresh token expired after 90 days of inactivity. Please log in again.");
        }

        User user = userRepository.findWithDetailsById(session.getUserId())
                .orElseThrow(() -> new UnauthorizedException(
                        "USER_NOT_FOUND", "User account no longer exists."));

        ensureAccountCanLogin(user);
        session.slideExpiry(now);
        refreshTokenRepository.save(session);

        return issueAccessToken(user, request.refreshToken());
    }

    @Override
    @Transactional
    public void logout(LogoutRequest request) {
        String hash = TokenHashUtil.sha256Hex(request.refreshToken());
        refreshTokenRepository.findByTokenHash(hash).ifPresent(token -> {
            if (!token.isRevoked()) {
                token.revoke(Instant.now());
                refreshTokenRepository.save(token);
            }
        });
    }

    private void ensureAccountCanLogin(User user) {
        AccountStatus status = user.getAccountStatus();
        if (status != AccountStatus.ACTIVE
                && status != AccountStatus.PENDING_APPROVAL
                && status != AccountStatus.REJECTED) {
            throw new ForbiddenOperationException(
                    "ACCOUNT_NOT_ACTIVE",
                    "Account is currently " + status + " and cannot log in.");
        }
    }

    private AuthResponse issueAccessToken(User user, String rawRefreshToken) {
        boolean limited = user.getAccountStatus() == AccountStatus.PENDING_APPROVAL
                || user.getAccountStatus() == AccountStatus.REJECTED;
        AuthenticatedUser principal = new AuthenticatedUser(
                user.getId(),
                user.getCentre().getId(),
                user.getRole().name(),
                user.isActiveIm(),
                limited
        );
        Instant now = Instant.now();
        String accessToken = jwtTokenProvider.generateAccessToken(principal);
        Instant expiresAt = jwtTokenProvider.calculateAccessTokenExpiry(now);
        return new AuthResponse(accessToken, rawRefreshToken, "Bearer", expiresAt);
    }

    private String generateRefreshToken() {
        byte[] bytes = new byte[48];
        SECURE_RANDOM.nextBytes(bytes);
        return Base64.getUrlEncoder().withoutPadding().encodeToString(bytes);
    }
}
