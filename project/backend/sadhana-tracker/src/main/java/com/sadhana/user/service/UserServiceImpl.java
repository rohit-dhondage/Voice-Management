package com.sadhana.user.service;

import com.sadhana.auth.dto.OtpRequestResponse;
import com.sadhana.auth.entity.OtpPurpose;
import com.sadhana.auth.service.OtpService;
import com.sadhana.common.exception.BusinessConflictException;
import com.sadhana.common.exception.ResourceNotFoundException;
import com.sadhana.user.dto.AuditHistoryItemResponse;
import com.sadhana.user.dto.MobileChangeRequest;
import com.sadhana.user.dto.MobileChangeVerifyRequest;
import com.sadhana.user.dto.UpdateUserProfileRequest;
import com.sadhana.user.dto.UserProfileMapper;
import com.sadhana.user.dto.UserProfileResponse;
import com.sadhana.user.entity.User;
import com.sadhana.user.entity.UserAuditHistory;
import com.sadhana.user.repository.UserAuditHistoryRepository;
import com.sadhana.user.repository.UserRepository;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.Objects;
import java.util.UUID;

@Service
public class UserServiceImpl implements UserService {

    private final UserRepository userRepository;
    private final UserAuditHistoryRepository auditHistoryRepository;
    private final UserProfileMapper mapper;
    private final OtpService otpService;

    public UserServiceImpl(
            UserRepository userRepository,
            UserAuditHistoryRepository auditHistoryRepository,
            UserProfileMapper mapper,
            OtpService otpService
    ) {
        this.userRepository = userRepository;
        this.auditHistoryRepository = auditHistoryRepository;
        this.mapper = mapper;
        this.otpService = otpService;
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
