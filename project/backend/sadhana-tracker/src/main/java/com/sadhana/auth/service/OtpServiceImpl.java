package com.sadhana.auth.service;

import com.sadhana.auth.dto.OtpRequestResponse;
import com.sadhana.auth.dto.OtpVerifyResponse;
import com.sadhana.auth.entity.OtpPurpose;
import com.sadhana.auth.entity.OtpVerification;
import com.sadhana.auth.repository.OtpVerificationRepository;
import com.sadhana.common.exception.RateLimitExceededException;
import com.sadhana.common.exception.UnauthorizedException;
import com.sadhana.common.util.TokenHashUtil;
import com.sadhana.config.OtpProperties;
import org.springframework.core.env.Environment;
import org.springframework.core.env.Profiles;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.security.SecureRandom;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.Base64;

@Service
public class OtpServiceImpl implements OtpService {

    private static final SecureRandom SECURE_RANDOM = new SecureRandom();
    private static final int MAX_WRONG_ATTEMPTS = 5;
    private static final long MAX_REQUESTS_PER_MOBILE_PER_HOUR = 5L;
    private static final long MAX_REQUESTS_PER_IP_PER_DAY = 20L;

    private final OtpVerificationRepository otpRepository;
    private final OtpProperties otpProperties;
    private final OtpSender otpSender;
    private final Environment environment;

    public OtpServiceImpl(
            OtpVerificationRepository otpRepository,
            OtpProperties otpProperties,
            OtpSender otpSender,
            Environment environment
    ) {
        this.otpRepository = otpRepository;
        this.otpProperties = otpProperties;
        this.otpSender = otpSender;
        this.environment = environment;
    }

    @Override
    @Transactional
    public OtpRequestResponse requestOtp(String mobileNumber, OtpPurpose purpose) {
        return requestOtp(mobileNumber, purpose, null);
    }

    @Override
    @Transactional
    public OtpRequestResponse requestOtp(String mobileNumber, OtpPurpose purpose, String clientIp) {
        Instant now = Instant.now();

        otpRepository.findTopByMobileNumberAndPurposeOrderByCreatedAtDesc(mobileNumber, purpose)
                .ifPresent(latest -> {
                    Instant allowedAt = latest.getCreatedAt()
                            .plusSeconds(otpProperties.resendCooldownSeconds());
                    if (now.isBefore(allowedAt)) {
                        long waitSeconds = ChronoUnit.SECONDS.between(now, allowedAt) + 1;
                        throw new RateLimitExceededException(
                                "Please wait " + waitSeconds + " seconds before requesting another OTP.",
                                waitSeconds);
                    }
                });

        long hourlyCount = otpRepository.countByMobileNumberAndCreatedAtAfter(
                mobileNumber, now.minus(1, ChronoUnit.HOURS));
        if (hourlyCount >= MAX_REQUESTS_PER_MOBILE_PER_HOUR) {
            throw new RateLimitExceededException(
                    "Hourly OTP request limit reached for this mobile number. Try again later.",
                    3600L);
        }

        if (clientIp != null && !clientIp.isBlank()) {
            long dailyIpCount = otpRepository.countByRequestIpAndCreatedAtAfter(
                    clientIp, now.minus(1, ChronoUnit.DAYS));
            if (dailyIpCount >= MAX_REQUESTS_PER_IP_PER_DAY) {
                throw new RateLimitExceededException(
                        "Daily OTP request limit reached from this network. Try again tomorrow.",
                        3600L);
            }
        }

        String rawOtp = environment.acceptsProfiles(Profiles.of("dev"))
                ? "123456"
                : generateNumericOtp(otpProperties.length());
        Instant expiresAt = now.plus(otpProperties.expiryMinutes(), ChronoUnit.MINUTES);

        OtpVerification record = new OtpVerification();
        record.setMobileNumber(mobileNumber);
        record.setPurpose(purpose);
        record.setOtpHash(TokenHashUtil.sha256Hex(rawOtp));
        record.setExpiresAt(expiresAt);
        record.setRequestIp(clientIp);
        otpRepository.save(record);

        otpSender.sendOtp(mobileNumber, rawOtp, purpose);

        return new OtpRequestResponse(expiresAt, otpProperties.resendCooldownSeconds());
    }

    @Override
    @Transactional(noRollbackFor = {UnauthorizedException.class, RateLimitExceededException.class})
    public OtpVerifyResponse verifyOtp(String mobileNumber, String otp, OtpPurpose purpose) {
        Instant now = Instant.now();

        OtpVerification record = otpRepository
                .findTopByMobileNumberAndPurposeOrderByCreatedAtDesc(mobileNumber, purpose)
                .orElseThrow(() -> new UnauthorizedException("OTP_NOT_FOUND", "No active OTP found for this mobile number."));

        if (record.isVerified()) {
            throw new UnauthorizedException("OTP_ALREADY_USED", "This OTP has already been used.");
        }
        if (record.getFailedAttempts() >= MAX_WRONG_ATTEMPTS) {
            throw new RateLimitExceededException(
                    "OTP_ATTEMPTS_EXCEEDED",
                    "This OTP was invalidated after 5 failed attempts. Please request a new OTP.",
                    otpProperties.resendCooldownSeconds());
        }
        if (now.isAfter(record.getExpiresAt())) {
            throw new UnauthorizedException("OTP_EXPIRED", "OTP has expired. Please request a new one.");
        }
        if (!TokenHashUtil.sha256Hex(otp).equals(record.getOtpHash())) {
            int attempts = record.getFailedAttempts() + 1;
            record.setFailedAttempts(attempts);
            otpRepository.save(record);
            int remaining = MAX_WRONG_ATTEMPTS - attempts;
            if (remaining <= 0) {
                throw new RateLimitExceededException(
                        "OTP_ATTEMPTS_EXCEEDED",
                        "Warning: 5 failed attempts reached. This OTP is now invalidated; please request a new OTP.",
                        otpProperties.resendCooldownSeconds());
            }
            throw new UnauthorizedException(
                    "INVALID_OTP",
                    "The submitted OTP is incorrect. Warning: " + remaining + " attempt(s) remaining.");
        }

        String rawVerificationToken = generateRandomToken();
        Instant tokenExpiresAt = now.plus(otpProperties.verificationTokenExpiryMinutes(), ChronoUnit.MINUTES);

        record.setVerified(true);
        record.setVerificationTokenHash(TokenHashUtil.sha256Hex(rawVerificationToken));
        record.setVerificationTokenExpiresAt(tokenExpiresAt);
        otpRepository.save(record);

        return new OtpVerifyResponse(rawVerificationToken, tokenExpiresAt);
    }

    @Override
    @Transactional
    public void consumeVerificationToken(String mobileNumber, String verificationToken, OtpPurpose purpose) {
        OtpVerification record = validateAndConsumeToken(verificationToken, purpose);
        if (!record.getMobileNumber().equals(mobileNumber)) {
            throw new UnauthorizedException(
                    "INVALID_VERIFICATION_TOKEN", "Verification token does not match mobile number.");
        }
    }

    @Override
    @Transactional
    public String consumeVerificationTokenAndGetMobile(String verificationToken, OtpPurpose purpose) {
        return validateAndConsumeToken(verificationToken, purpose).getMobileNumber();
    }

    @Override
    @Transactional(readOnly = true)
    public void assertValidUnconsumedToken(String verificationToken, OtpPurpose purpose) {
        validateTokenWithoutConsuming(verificationToken, purpose);
    }

    private OtpVerification validateAndConsumeToken(String verificationToken, OtpPurpose purpose) {
        OtpVerification record = validateTokenWithoutConsuming(verificationToken, purpose);
        record.setVerificationTokenConsumed(true);
        otpRepository.save(record);
        return record;
    }

    private OtpVerification validateTokenWithoutConsuming(String verificationToken, OtpPurpose purpose) {
        Instant now = Instant.now();
        String tokenHash = TokenHashUtil.sha256Hex(verificationToken);

        OtpVerification record = otpRepository
                .findByVerificationTokenHashAndPurpose(tokenHash, purpose)
                .orElseThrow(() -> new UnauthorizedException(
                        "INVALID_VERIFICATION_TOKEN", "Invalid verification token."));

        if (record.isVerificationTokenConsumed()) {
            throw new UnauthorizedException(
                    "VERIFICATION_TOKEN_USED", "Verification token has already been consumed.");
        }
        if (record.getVerificationTokenExpiresAt() == null
                || now.isAfter(record.getVerificationTokenExpiresAt())) {
            throw new UnauthorizedException(
                    "VERIFICATION_TOKEN_EXPIRED", "Verification token has expired. Please verify OTP again.");
        }
        return record;
    }

    private String generateNumericOtp(int length) {
        int bound = (int) Math.pow(10, length);
        int value = SECURE_RANDOM.nextInt(bound);
        return String.format("%0" + length + "d", value);
    }

    private String generateRandomToken() {
        byte[] bytes = new byte[32];
        SECURE_RANDOM.nextBytes(bytes);
        return Base64.getUrlEncoder().withoutPadding().encodeToString(bytes);
    }
}
