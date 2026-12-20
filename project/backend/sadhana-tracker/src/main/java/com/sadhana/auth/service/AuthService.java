package com.sadhana.auth.service;

import com.sadhana.auth.dto.AuthResponse;
import com.sadhana.auth.dto.LoginRequest;
import com.sadhana.auth.dto.LogoutRequest;
import com.sadhana.auth.dto.RefreshTokenRequest;

/**
 * Service contract for Mobile OTP login, JWT token refresh, and logout.
 */
public interface AuthService {

    AuthResponse login(LoginRequest request);

    AuthResponse refresh(RefreshTokenRequest request);

    void logout(LogoutRequest request);
}
