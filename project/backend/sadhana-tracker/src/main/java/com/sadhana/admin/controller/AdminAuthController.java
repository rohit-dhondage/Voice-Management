package com.sadhana.admin.controller;

import com.sadhana.admin.dto.AdminAuthResponse;
import com.sadhana.admin.dto.AdminLoginRequest;
import com.sadhana.admin.dto.AdminMfaChallengeResponse;
import com.sadhana.admin.dto.AdminMfaVerifyRequest;
import com.sadhana.admin.dto.AdminProfileResponse;
import com.sadhana.admin.dto.AdminRefreshRequest;
import com.sadhana.admin.security.AdminPrincipal;
import com.sadhana.admin.service.AdminAuthService;
import com.sadhana.common.response.ApiResponse;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * Developer/Administrator authentication endpoints (email + password + TOTP MFA).
 */
@RestController
@RequestMapping("/api/v1/admin")
public class AdminAuthController {

    private final AdminAuthService adminAuthService;

    public AdminAuthController(AdminAuthService adminAuthService) {
        this.adminAuthService = adminAuthService;
    }

    @PostMapping("/auth/login")
    public ApiResponse<AdminMfaChallengeResponse> login(
            @Valid @RequestBody AdminLoginRequest request, HttpServletRequest http) {
        return ApiResponse.ok("MFA challenge issued", adminAuthService.login(request, resolveIp(http)));
    }

    @PostMapping("/auth/mfa/verify")
    public ApiResponse<AdminAuthResponse> verifyMfa(
            @Valid @RequestBody AdminMfaVerifyRequest request, HttpServletRequest http) {
        return ApiResponse.ok("Admin authenticated", adminAuthService.verifyMfa(request, resolveIp(http)));
    }

    private String resolveIp(HttpServletRequest req) {
        String fwd = req.getHeader("X-Forwarded-For");
        return (fwd != null && !fwd.isBlank()) ? fwd.split(",")[0].trim() : req.getRemoteAddr();
    }

    @PostMapping("/auth/refresh")
    public ApiResponse<AdminAuthResponse> refresh(@Valid @RequestBody AdminRefreshRequest request) {
        return ApiResponse.ok("Token refreshed", adminAuthService.refresh(request));
    }

    @PostMapping("/auth/logout")
    public ApiResponse<Void> logout(@Valid @RequestBody AdminRefreshRequest request) {
        adminAuthService.logout(request);
        return ApiResponse.ok("Logged out");
    }

    @GetMapping("/me")
    public ApiResponse<AdminProfileResponse> getMe(@AuthenticationPrincipal AdminPrincipal admin) {
        return ApiResponse.ok("Admin profile retrieved", adminAuthService.getMe(admin.adminId()));
    }
}
