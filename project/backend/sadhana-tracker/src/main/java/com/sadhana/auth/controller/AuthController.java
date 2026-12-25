package com.sadhana.auth.controller;

import com.sadhana.auth.dto.AuthResponse;
import com.sadhana.auth.dto.LoginRequest;
import com.sadhana.auth.dto.LogoutRequest;
import com.sadhana.auth.dto.OtpRequest;
import com.sadhana.auth.dto.OtpRequestResponse;
import com.sadhana.auth.dto.OtpVerifyRequest;
import com.sadhana.auth.dto.OtpVerifyResponse;
import com.sadhana.auth.dto.RefreshTokenRequest;
import com.sadhana.auth.service.AuthService;
import com.sadhana.auth.service.OtpService;
import com.sadhana.common.response.ApiResponse;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * REST endpoints for Mobile OTP authentication, token refresh, and logout.
 */
@RestController
@RequestMapping("/api/v1/auth")
public class AuthController {

    private final OtpService otpService;
    private final AuthService authService;

    public AuthController(OtpService otpService, AuthService authService) {
        this.otpService = otpService;
        this.authService = authService;
    }

    @PostMapping("/otp/request")
    public ApiResponse<OtpRequestResponse> requestOtp(
            @Valid @RequestBody OtpRequest request,
            HttpServletRequest httpRequest
    ) {
        String clientIp = httpRequest.getHeader("X-Forwarded-For");
        if (clientIp == null || clientIp.isBlank()) {
            clientIp = httpRequest.getRemoteAddr();
        }
        return ApiResponse.ok(
                "OTP sent successfully",
                otpService.requestOtp(request.mobileNumber(), request.purpose(), clientIp));
    }

    @PostMapping("/otp/verify")
    public ApiResponse<OtpVerifyResponse> verifyOtp(@Valid @RequestBody OtpVerifyRequest request) {
        return ApiResponse.ok(
                "OTP verified successfully",
                otpService.verifyOtp(request.mobileNumber(), request.otp(), request.purpose()));
    }

    @PostMapping("/login")
    public ApiResponse<AuthResponse> login(@Valid @RequestBody LoginRequest request) {
        return ApiResponse.ok("Login successful", authService.login(request));
    }

    @PostMapping("/refresh")
    public ApiResponse<AuthResponse> refresh(@Valid @RequestBody RefreshTokenRequest request) {
        return ApiResponse.ok("Token refreshed successfully", authService.refresh(request));
    }

    @PostMapping("/logout")
    public ApiResponse<Void> logout(@Valid @RequestBody LogoutRequest request) {
        authService.logout(request);
        return ApiResponse.ok("Logged out successfully");
    }
}
