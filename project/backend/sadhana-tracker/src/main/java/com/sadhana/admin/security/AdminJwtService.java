package com.sadhana.admin.security;

import io.jsonwebtoken.Claims;
import io.jsonwebtoken.JwtException;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.security.Keys;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import javax.crypto.SecretKey;
import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.Date;
import java.util.Optional;
import java.util.UUID;

/**
 * Separate JWT provider for Developer/Admin endpoints (distinct key + aud: sadhana-admin).
 */
@Component
public class AdminJwtService {

    private static final String AUDIENCE = "sadhana-admin";
    private static final String CLAIM_EMAIL = "email";
    private static final String CLAIM_NAME = "fullName";
    private static final String CLAIM_TYPE = "tokenType";

    private final SecretKey signingKey;
    private final String issuer;

    public AdminJwtService(
            @Value("${app.admin.jwt.secret:dev-only-admin-sadhana-tracker-jwt-secret-key-2026}") String secret,
            @Value("${app.security.jwt.issuer:sadhana-tracker}") String issuer
    ) {
        this.signingKey = Keys.hmacShaKeyFor(secret.getBytes(StandardCharsets.UTF_8));
        this.issuer = issuer;
    }

    public record ChallengeClaims(UUID adminId, String jti) {}

    public String generateChallengeToken(UUID adminId, String email) {
        Instant now = Instant.now();
        return Jwts.builder()
                .id(UUID.randomUUID().toString())
                .issuer(issuer)
                .subject(adminId.toString())
                .audience().add(AUDIENCE).and()
                .claim(CLAIM_EMAIL, email)
                .claim(CLAIM_TYPE, "MFA_CHALLENGE")
                .issuedAt(Date.from(now))
                .expiration(Date.from(now.plus(5, ChronoUnit.MINUTES)))
                .signWith(signingKey)
                .compact();
    }

    public Optional<ChallengeClaims> parseChallengeToken(String token) {
        try {
            Claims claims = Jwts.parser()
                    .verifyWith(signingKey)
                    .requireIssuer(issuer)
                    .requireAudience(AUDIENCE)
                    .build()
                    .parseSignedClaims(token)
                    .getPayload();
            if (!"MFA_CHALLENGE".equals(claims.get(CLAIM_TYPE, String.class)) || claims.getId() == null) {
                return Optional.empty();
            }
            return Optional.of(new ChallengeClaims(UUID.fromString(claims.getSubject()), claims.getId()));
        } catch (JwtException | IllegalArgumentException ex) {
            return Optional.empty();
        }
    }

    public String generateAdminAccessToken(AdminPrincipal principal) {
        Instant now = Instant.now();
        return Jwts.builder()
                .issuer(issuer)
                .subject(principal.adminId().toString())
                .audience().add(AUDIENCE).and()
                .claim(CLAIM_EMAIL, principal.email())
                .claim(CLAIM_NAME, principal.fullName())
                .claim(CLAIM_TYPE, "ADMIN_ACCESS")
                .issuedAt(Date.from(now))
                .expiration(Date.from(now.plus(15, ChronoUnit.MINUTES)))
                .signWith(signingKey)
                .compact();
    }

    public Optional<AdminPrincipal> parseAdminAccessToken(String token) {
        try {
            Claims claims = Jwts.parser()
                    .verifyWith(signingKey)
                    .requireIssuer(issuer)
                    .requireAudience(AUDIENCE)
                    .build()
                    .parseSignedClaims(token)
                    .getPayload();
            if (!"ADMIN_ACCESS".equals(claims.get(CLAIM_TYPE, String.class))) {
                return Optional.empty();
            }
            return Optional.of(new AdminPrincipal(
                    UUID.fromString(claims.getSubject()),
                    claims.get(CLAIM_EMAIL, String.class),
                    claims.get(CLAIM_NAME, String.class)
            ));
        } catch (JwtException | IllegalArgumentException ex) {
            return Optional.empty();
        }
    }
}
