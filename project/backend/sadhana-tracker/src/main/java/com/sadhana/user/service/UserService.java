package com.sadhana.user.service;

import com.sadhana.auth.dto.OtpRequestResponse;
import com.sadhana.user.dto.AuditHistoryItemResponse;
import com.sadhana.user.dto.MobileChangeRequest;
import com.sadhana.user.dto.MobileChangeVerifyRequest;
import com.sadhana.user.dto.UpdateUserProfileRequest;
import com.sadhana.user.dto.UserProfileResponse;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;

import java.util.UUID;

/**
 * Service contract for authenticated user profile, audit history, and mobile number changes.
 */
public interface UserService {

    UserProfileResponse getMyProfile(UUID userId);

    UserProfileResponse updateMyProfile(UUID userId, UpdateUserProfileRequest request);

    Page<AuditHistoryItemResponse> getMyHistory(UUID userId, Pageable pageable);

    OtpRequestResponse requestMobileChange(UUID userId, MobileChangeRequest request);

    UserProfileResponse verifyMobileChange(UUID userId, MobileChangeVerifyRequest request);
}
