package com.sadhana.auth.service;

import com.sadhana.auth.entity.OtpPurpose;

/**
 * Abstraction for OTP delivery (e.g. SMS gateway, WhatsApp, or dev logger).
 */
public interface OtpSender {

    void sendOtp(String mobileNumber, String otp, OtpPurpose purpose);
}
