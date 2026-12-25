package com.sadhana.user.service;

import com.sadhana.auth.dto.OtpRequestResponse;
import com.sadhana.user.dto.AuditHistoryItemResponse;
import com.sadhana.user.dto.MobileChangeRequest;
import com.sadhana.user.dto.MobileChangeVerifyRequest;
import com.sadhana.user.dto.NotificationSettingsRequest;
import com.sadhana.user.dto.OnBreakToggleRequest;
import com.sadhana.user.dto.ProfilePhotoUploadResponse;
import com.sadhana.user.dto.UpdateUserProfileRequest;
import com.sadhana.user.dto.UserProfileResponse;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.web.multipart.MultipartFile;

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

    NotificationSettingsRequest updateNotificationSettings(UUID userId, NotificationSettingsRequest request);

    ProfilePhotoUploadResponse uploadProfilePhoto(UUID authenticatedUserId, String verificationToken, MultipartFile file);

    UserProfileResponse toggleOnBreak(UUID userId, OnBreakToggleRequest request);

    void requestAccountDeletion(UUID userId);
}
