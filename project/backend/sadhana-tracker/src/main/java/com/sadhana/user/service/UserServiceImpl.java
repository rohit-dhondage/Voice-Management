package com.sadhana.user.service;

import com.sadhana.auth.dto.OtpRequestResponse;
import com.sadhana.auth.entity.OtpPurpose;
import com.sadhana.auth.service.OtpService;
import com.sadhana.common.exception.BusinessConflictException;
import com.sadhana.common.exception.ResourceNotFoundException;
import com.sadhana.common.exception.UnauthorizedException;
import com.sadhana.common.util.IstTimeUtil;
import com.sadhana.seva.entity.SevaAssignmentStatus;
import com.sadhana.seva.repository.SevaAssignmentRepository;
import com.sadhana.user.dto.AuditHistoryItemResponse;
import com.sadhana.user.dto.MobileChangeRequest;
import com.sadhana.user.dto.MobileChangeVerifyRequest;
import com.sadhana.user.dto.NotificationSettingsRequest;
import com.sadhana.user.dto.OnBreakToggleRequest;
import com.sadhana.user.dto.ProfilePhotoUploadResponse;
import com.sadhana.user.dto.UpdateUserProfileRequest;
import com.sadhana.user.dto.UserProfileMapper;
import com.sadhana.user.dto.UserProfileResponse;
import com.sadhana.user.entity.AccountDeletionRequest;
import com.sadhana.user.entity.User;
import com.sadhana.user.entity.UserAuditHistory;
import com.sadhana.user.entity.UserBreakPeriod;
import com.sadhana.user.repository.AccountDeletionRequestRepository;
import com.sadhana.user.repository.UserAuditHistoryRepository;
import com.sadhana.user.repository.UserBreakPeriodRepository;
import com.sadhana.user.repository.UserRepository;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

import java.util.Objects;
import java.util.UUID;

@Service
public class UserServiceImpl implements UserService {

    private final UserRepository userRepository;
    private final UserAuditHistoryRepository auditHistoryRepository;
    private final UserProfileMapper mapper;
    private final OtpService otpService;
    private final ProfilePhotoStorageService photoStorageService;
    private final SevaAssignmentRepository sevaAssignmentRepository;
    private final UserBreakPeriodRepository breakPeriodRepository;
    private final AccountDeletionRequestRepository deletionRequestRepository;

    public UserServiceImpl(
            UserRepository userRepository,
            UserAuditHistoryRepository auditHistoryRepository,
            UserProfileMapper mapper,
            OtpService otpService,
            ProfilePhotoStorageService photoStorageService,
            SevaAssignmentRepository sevaAssignmentRepository,
            UserBreakPeriodRepository breakPeriodRepository,
            AccountDeletionRequestRepository deletionRequestRepository
    ) {
        this.userRepository = userRepository;
        this.auditHistoryRepository = auditHistoryRepository;
        this.mapper = mapper;
        this.otpService = otpService;
        this.photoStorageService = photoStorageService;
        this.sevaAssignmentRepository = sevaAssignmentRepository;
        this.breakPeriodRepository = breakPeriodRepository;
        this.deletionRequestRepository = deletionRequestRepository;
    }

    @Override
    @Transactional(readOnly = true)
    public UserProfileResponse getMyProfile(UUID userId) {
        User user = loadUserWithDetails(userId);
        return mapper.toProfileResponse(user);
    }

    @Override
    @Transactional
    public UserProfileResponse updateMyProfile(UUID userId, UpdateUserProfileRequest request) {
        User user = loadUserWithDetails(userId);

        if (request.fullName() != null && !request.fullName().isBlank()
                && !Objects.equals(user.getFullName(), request.fullName())) {
            String previous = user.getFullName();
            user.setFullName(request.fullName().trim());
            recordAudit(user, "PROFILE_NAME_UPDATED", previous, user.getFullName());
        }

        if (request.email() != null && !Objects.equals(user.getEmail(), request.email())) {
            String previous = user.getEmail();
            user.setEmail(request.email().trim());
            recordAudit(user, "PROFILE_EMAIL_UPDATED", previous, user.getEmail());
        }

        if (request.profilePhotoUrl() != null
                && !Objects.equals(user.getProfilePhotoUrl(), request.profilePhotoUrl())) {
            String previous = user.getProfilePhotoUrl();
            user.setProfilePhotoUrl(request.profilePhotoUrl().trim());
            recordAudit(user, "PROFILE_PHOTO_UPDATED", previous, user.getProfilePhotoUrl());
        }

        userRepository.save(user);
        return mapper.toProfileResponse(user);
    }

    @Override
    @Transactional(readOnly = true)
    public Page<AuditHistoryItemResponse> getMyHistory(UUID userId, Pageable pageable) {
        return auditHistoryRepository.findByUserIdOrderByCreatedAtDesc(userId, pageable)
                .map(mapper::toAuditResponse);
    }

    @Override
    @Transactional
    public OtpRequestResponse requestMobileChange(UUID userId, MobileChangeRequest request) {
        User user = loadUserWithDetails(userId);
        if (Objects.equals(user.getMobileNumber(), request.newMobileNumber())) {
            throw new BusinessConflictException(
                    "SAME_MOBILE_NUMBER", "New mobile number must be different from current number.");
        }
        if (userRepository.existsByMobileNumber(request.newMobileNumber())) {
            throw new BusinessConflictException(
                    "MOBILE_ALREADY_REGISTERED", "This mobile number is already registered.");
        }
        return otpService.requestOtp(request.newMobileNumber(), OtpPurpose.MOBILE_CHANGE);
    }

    @Override
    @Transactional
    public UserProfileResponse verifyMobileChange(UUID userId, MobileChangeVerifyRequest request) {
        User user = loadUserWithDetails(userId);
        if (userRepository.existsByMobileNumber(request.newMobileNumber())) {
            throw new BusinessConflictException(
                    "MOBILE_ALREADY_REGISTERED", "This mobile number is already registered.");
        }

        otpService.verifyOtp(request.newMobileNumber(), request.otp(), OtpPurpose.MOBILE_CHANGE);

        String previousMobile = user.getMobileNumber();
        user.setMobileNumber(request.newMobileNumber());
        userRepository.save(user);

        recordAudit(user, "MOBILE_NUMBER_CHANGED", previousMobile, request.newMobileNumber());
        return mapper.toProfileResponse(user);
    }

    @Override
    @Transactional
    public NotificationSettingsRequest updateNotificationSettings(UUID userId, NotificationSettingsRequest request) {
        User user = loadUserWithDetails(userId);
        boolean enabled = Boolean.TRUE.equals(request.dailySadhanaReminderEnabled());
        user.setDailySadhanaReminderEnabled(enabled);
        userRepository.save(user);
        return new NotificationSettingsRequest(enabled);
    }

    @Override
    @Transactional
    public ProfilePhotoUploadResponse uploadProfilePhoto(
            UUID authenticatedUserId, String verificationToken, MultipartFile file) {
        if (authenticatedUserId == null) {
            if (verificationToken == null || verificationToken.isBlank()) {
                throw new UnauthorizedException(
                        "UNAUTHORIZED", "Bearer token or X-Verification-Token header is required.");
            }
            otpService.assertValidUnconsumedToken(verificationToken.trim(), OtpPurpose.REGISTRATION);
            return new ProfilePhotoUploadResponse(photoStorageService.store(file));
        }

        User user = loadUserWithDetails(authenticatedUserId);
        String previous = user.getProfilePhotoUrl();
        String storedUrl = photoStorageService.store(file);
        user.setProfilePhotoUrl(storedUrl);
        userRepository.save(user);
        recordAudit(user, "PROFILE_PHOTO_UPDATED", previous, storedUrl);
        return new ProfilePhotoUploadResponse(storedUrl);
    }

    @Override
    @Transactional
    public UserProfileResponse toggleOnBreak(UUID userId, OnBreakToggleRequest request) {
        User user = loadUserWithDetails(userId);
        boolean targetBreak = Boolean.TRUE.equals(request.onBreak());
        if (user.isOnBreak() == targetBreak) {
            return mapper.toProfileResponse(user);
        }

        java.time.LocalDate todayIst = IstTimeUtil.todayIst();
        if (targetBreak) {
            boolean hasFutureSevas = sevaAssignmentRepository
                    .existsByDevoteeIdAndAssignmentDateGreaterThanEqualAndStatusNot(
                            userId, todayIst, SevaAssignmentStatus.RELEASED);
            if (hasFutureSevas) {
                throw new BusinessConflictException(
                        "ACTIVE_FUTURE_SEVAS_EXIST",
                        "Cannot turn On Break while holding booked Sevas from today onward. "
                                + "Get a replacement or ask the IM to release them.");
            }
            user.setOnBreak(true);
            breakPeriodRepository.save(new UserBreakPeriod(userId, todayIst));
        } else {
            user.setOnBreak(false);
            breakPeriodRepository.findTopByUserIdAndEndDateIstIsNullOrderByStartDateIstDesc(userId)
                    .ifPresent(period -> {
                        period.setEndDateIst(todayIst);
                        breakPeriodRepository.save(period);
                    });
        }

        userRepository.save(user);
        recordAudit(user, "ON_BREAK_TOGGLED", Boolean.toString(!targetBreak), Boolean.toString(targetBreak));
        return mapper.toProfileResponse(user);
    }

    @Override
    @Transactional
    public void requestAccountDeletion(UUID userId) {
        User user = loadUserWithDetails(userId);
        if (deletionRequestRepository.existsByUserIdAndStatus(userId, "PENDING")) {
            throw new BusinessConflictException(
                    "DELETION_REQUEST_EXISTS", "An account deletion request is already pending.");
        }
        deletionRequestRepository.save(new AccountDeletionRequest(userId, user.getCentre().getId()));
        recordAudit(user, "ACCOUNT_DELETION_REQUESTED", user.getAccountStatus().name(), "PENDING");
    }

    private User loadUserWithDetails(UUID userId) {
        return userRepository.findWithDetailsById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User", userId));
    }

    private void recordAudit(User user, String action, String previousValue, String newValue) {
        auditHistoryRepository.save(new UserAuditHistory(
                user.getId(),
                action,
                user.getId(),
                user.getFullName(),
                previousValue,
                newValue,
                null
        ));
    }
}
