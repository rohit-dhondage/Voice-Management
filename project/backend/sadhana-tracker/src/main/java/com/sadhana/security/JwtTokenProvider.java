package com.sadhana.security;

import java.time.Instant;
import java.util.Optional;

/**
 * Abstraction for JWT access token generation and verification.
 */
public interface JwtTokenProvider {

    String generateAccessToken(AuthenticatedUser user);

    Instant calculateAccessTokenExpiry(Instant issuedAt);

    Optional<AuthenticatedUser> parseAndValidate(String token);
}
