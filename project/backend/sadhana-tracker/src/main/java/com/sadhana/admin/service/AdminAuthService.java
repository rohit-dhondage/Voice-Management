package com.sadhana.admin.service;

import com.sadhana.admin.dto.AdminAuthResponse;
import com.sadhana.admin.dto.AdminLoginRequest;
import com.sadhana.admin.dto.AdminMfaChallengeResponse;
import com.sadhana.admin.dto.AdminMfaVerifyRequest;
import com.sadhana.admin.dto.AdminProfileResponse;
import com.sadhana.admin.dto.AdminRefreshRequest;

import java.util.UUID;

public interface AdminAuthService {

    AdminMfaChallengeResponse login(AdminLoginRequest request, String clientIp);

    AdminAuthResponse verifyMfa(AdminMfaVerifyRequest request, String clientIp);

    AdminAuthResponse refresh(AdminRefreshRequest request);

    void logout(AdminRefreshRequest request);

    AdminProfileResponse getMe(UUID adminId);
}
