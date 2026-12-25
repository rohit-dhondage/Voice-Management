package com.sadhana.admin.dto;

public record AdminMfaChallengeResponse(
        String challengeToken,
        boolean mfaRequired
) {
}
