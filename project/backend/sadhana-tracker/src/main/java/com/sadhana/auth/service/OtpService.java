package com.sadhana.auth.service;

import com.sadhana.auth.dto.OtpRequestResponse;
import com.sadhana.auth.dto.OtpVerifyResponse;
import com.sadhana.auth.entity.OtpPurpose;

/**
 * Service contract for OTP issuance, verification, and verification-token consumption.
 */
public interface OtpService {

    OtpRequestResponse requestOtp(String mobileNumber, OtpPurpose purpose);

    OtpRequestResponse requestOtp(String mobileNumber, OtpPurpose purpose, String clientIp);

    OtpVerifyResponse verifyOtp(String mobileNumber, String otp, OtpPurpose purpose);

    void consumeVerificationToken(String mobileNumber, String verificationToken, OtpPurpose purpose);

    String consumeVerificationTokenAndGetMobile(String verificationToken, OtpPurpose purpose);

    void assertValidUnconsumedToken(String verificationToken, OtpPurpose purpose);
}
