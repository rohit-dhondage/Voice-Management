package com.sadhana.auth.service;

import com.sadhana.auth.entity.OtpPurpose;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;

/**
 * Development/default OTP sender that logs OTP dispatch without exposing OTPs in API responses.
 * Replace or override with a production SMS provider implementation when integrating gateway.
 */
@Slf4j
@Component
public class LoggingOtpSender implements OtpSender {

    @Override
    public void sendOtp(String mobileNumber, String otp, OtpPurpose purpose) {
        log.info("OTP dispatched to mobile={} for purpose={} [code={}]", mobileNumber, purpose, otp);
    }
}
