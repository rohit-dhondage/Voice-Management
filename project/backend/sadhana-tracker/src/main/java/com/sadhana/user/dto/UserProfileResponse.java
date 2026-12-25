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
        Instant createdAt
) {
    public record CounsellorRefResponse(
            UUID id,
            String name,
            UUID centreId,
            String centreName
    ) {
    }
}
