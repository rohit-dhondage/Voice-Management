package com.sadhana.security;

import java.util.UUID;

/**
 * Immutable authenticated user principal extracted from a verified JWT access token.
 * Never populated from client-submitted request fields.
 */
public record AuthenticatedUser(
        UUID userId,
        UUID centreId,
        String role,
        boolean activeIm,
        boolean limited
) {
    public AuthenticatedUser(UUID userId, UUID centreId, String role, boolean activeIm) {
        this(userId, centreId, role, activeIm, false);
    }
}
