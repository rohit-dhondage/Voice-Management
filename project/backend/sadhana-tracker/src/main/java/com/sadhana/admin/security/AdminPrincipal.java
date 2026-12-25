package com.sadhana.admin.security;

import java.util.UUID;

/**
 * Authenticated Developer/Admin principal (isolated from mobile AuthenticatedUser).
 */
public record AdminPrincipal(
        UUID adminId,
        String email,
        String fullName
) {
}
