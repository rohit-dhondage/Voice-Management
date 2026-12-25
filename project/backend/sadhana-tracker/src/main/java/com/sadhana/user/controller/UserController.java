package com.sadhana.user.controller;

import com.sadhana.auth.dto.OtpRequestResponse;
import com.sadhana.common.response.ApiResponse;
import com.sadhana.security.AuthenticatedUser;
import com.sadhana.user.dto.AuditHistoryItemResponse;
import com.sadhana.user.dto.MobileChangeRequest;
import com.sadhana.user.dto.MobileChangeVerifyRequest;
import com.sadhana.user.dto.NotificationSettingsRequest;
import com.sadhana.user.dto.OnBreakToggleRequest;
import com.sadhana.user.dto.ProfilePhotoUploadResponse;
import com.sadhana.user.dto.UpdateUserProfileRequest;
import com.sadhana.user.dto.UserProfileResponse;
import com.sadhana.user.service.UserService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

import java.util.List;
import java.util.UUID;

/**
 * REST endpoints for the authenticated user's profile, history, and mobile change.
 */
@Validated
@RestController
@RequestMapping("/api/v1/users/me")
public class UserController {

    private final UserService userService;

    public UserController(UserService userService) {
        this.userService = userService;
    }

    @GetMapping
    public ApiResponse<UserProfileResponse> getMyProfile(
            @AuthenticationPrincipal AuthenticatedUser currentUser
    ) {
        return ApiResponse.ok("User profile retrieved", userService.getMyProfile(currentUser.userId()));
    }

    @PatchMapping
    public ApiResponse<UserProfileResponse> updateMyProfile(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @Valid @RequestBody UpdateUserProfileRequest request
    ) {
        return ApiResponse.ok(
                "Profile updated successfully",
                userService.updateMyProfile(currentUser.userId(), request));
    }

    @GetMapping("/history")
    public ApiResponse<List<AuditHistoryItemResponse>> getMyHistory(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size
    ) {
        Page<AuditHistoryItemResponse> result =
                userService.getMyHistory(currentUser.userId(), PageRequest.of(page, size));
        return ApiResponse.paginated("User history retrieved", result);
    }

    @PostMapping("/mobile-change/request")
    public ApiResponse<OtpRequestResponse> requestMobileChange(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @Valid @RequestBody MobileChangeRequest request
    ) {
        return ApiResponse.ok(
                "OTP sent to new mobile number",
                userService.requestMobileChange(currentUser.userId(), request));
    }

    @PostMapping("/mobile-change/verify")
    public ApiResponse<UserProfileResponse> verifyMobileChange(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @Valid @RequestBody MobileChangeVerifyRequest request
    ) {
        return ApiResponse.ok(
                "Mobile number updated successfully",
                userService.verifyMobileChange(currentUser.userId(), request));
    }

    @PutMapping("/notification-settings")
    public ApiResponse<NotificationSettingsRequest> updateNotificationSettings(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @Valid @RequestBody NotificationSettingsRequest request
    ) {
        return ApiResponse.ok(
                "Notification settings updated",
                userService.updateNotificationSettings(currentUser.userId(), request));
    }

    @PostMapping("/profile-photo")
    public ApiResponse<ProfilePhotoUploadResponse> uploadProfilePhoto(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestHeader(value = "X-Verification-Token", required = false) String verificationToken,
            @RequestParam("file") MultipartFile file
    ) {
        UUID userId = currentUser != null ? currentUser.userId() : null;
        return ApiResponse.ok(
                "Profile photo uploaded successfully",
                userService.uploadProfilePhoto(userId, verificationToken, file));
    }

    @PutMapping("/break")
    public ApiResponse<UserProfileResponse> toggleOnBreak(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @Valid @RequestBody OnBreakToggleRequest request
    ) {
        return ApiResponse.ok(
                "Break status updated",
                userService.toggleOnBreak(currentUser.userId(), request));
    }

    @DeleteMapping
    @org.springframework.web.bind.annotation.ResponseStatus(HttpStatus.ACCEPTED)
    public ApiResponse<Void> requestAccountDeletion(
            @AuthenticationPrincipal AuthenticatedUser currentUser
    ) {
        userService.requestAccountDeletion(currentUser.userId());
        return ApiResponse.ok("Account deletion request recorded");
    }
}
