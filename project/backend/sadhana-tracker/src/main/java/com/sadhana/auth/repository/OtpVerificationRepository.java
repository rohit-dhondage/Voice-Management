package com.sadhana.auth.repository;

import com.sadhana.auth.entity.OtpPurpose;
import com.sadhana.auth.entity.OtpVerification;
import org.springframework.data.jpa.repository.JpaRepository;

import java.time.Instant;
import java.util.Optional;
import java.util.UUID;

public interface OtpVerificationRepository extends JpaRepository<OtpVerification, UUID> {

    Optional<OtpVerification> findTopByMobileNumberAndPurposeOrderByCreatedAtDesc(
            String mobileNumber, OtpPurpose purpose);

    Optional<OtpVerification> findByVerificationTokenHashAndPurpose(
            String verificationTokenHash, OtpPurpose purpose);

    long countByMobileNumberAndCreatedAtAfter(String mobileNumber, Instant after);

    long countByRequestIpAndCreatedAtAfter(String requestIp, Instant after);
}
