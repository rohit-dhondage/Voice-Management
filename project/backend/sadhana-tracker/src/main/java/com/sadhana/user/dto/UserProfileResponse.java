package com.sadhana.user.dto;

import com.sadhana.centre.dto.CentreSummaryResponse;
import com.sadhana.group.dto.GroupSummaryResponse;

import java.time.Instant;
import java.util.UUID;

/**
 * Authenticated user profile response.
 * Never exposes passwords, OTPs, or refresh tokens.
 */
public record UserProfileResponse(
        UUID id,
        String uniqueId,
        String fullName,
        String email,
        String mobileNumber,
        String role,
        boolean isIm,
        boolean isCentreHead,
        boolean onBreak,
        boolean dailySadhanaReminderEnabled,
        CentreSummaryResponse centre,
        GroupSummaryResponse group,
        CounsellorRefResponse counsellor,
        String residenceStatus,
        String accountStatus,
        String rejectionReason,
        String profilePhotoUrl,
        Instant createdAt,
        boolean isMpIncharge,
        String mpInchargeType,
        String centreDesignation
) {
    /** Backwards-compatible constructor for existing callers/tests. */
    public UserProfileResponse(
            UUID id,
            String uniqueId,
            String fullName,
            String email,
            String mobileNumber,
            String role,
            boolean isIm,
            boolean isCentreHead,
            boolean onBreak,
            boolean dailySadhanaReminderEnabled,
            CentreSummaryResponse centre,
            GroupSummaryResponse group,
            CounsellorRefResponse counsellor,
            String residenceStatus,
            String accountStatus,
            String rejectionReason,
            String profilePhotoUrl,
            Instant createdAt
    ) {
        this(
                id, uniqueId, fullName, email, mobileNumber, role, isIm,
                isCentreHead, onBreak, dailySadhanaReminderEnabled, centre,
                group, counsellor, residenceStatus, accountStatus,
                rejectionReason, profilePhotoUrl, createdAt,
                false, null, isIm ? "IM" : null
        );
    }

    public record CounsellorRefResponse(
            UUID id,
            String name,
            UUID centreId,
            String centreName
    ) {
    }
}
