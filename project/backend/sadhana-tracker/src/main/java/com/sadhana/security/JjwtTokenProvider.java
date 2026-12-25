package com.sadhana.security;

import com.sadhana.config.JwtProperties;
import io.jsonwebtoken.Claims;
import io.jsonwebtoken.JwtException;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.security.Keys;
import org.springframework.stereotype.Component;

import javax.crypto.SecretKey;
import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.Date;
import java.util.Optional;
import java.util.UUID;

/**
 * JJWT-based implementation of {@link JwtTokenProvider}.
 */
@Component
public class JjwtTokenProvider implements JwtTokenProvider {

    private static final String CLAIM_CENTRE_ID = "centreId";
    private static final String CLAIM_ROLE = "role";
    private static final String CLAIM_ACTIVE_IM = "activeIm";
    private static final String CLAIM_LIMITED = "limited";

    private final JwtProperties jwtProperties;
    private final SecretKey signingKey;

    public JjwtTokenProvider(JwtProperties jwtProperties) {
        this.jwtProperties = jwtProperties;
        this.signingKey = Keys.hmacShaKeyFor(jwtProperties.secret().getBytes(StandardCharsets.UTF_8));
    }

    @Override
    public String generateAccessToken(AuthenticatedUser user) {
        Instant now = Instant.now();
        Instant expiresAt = calculateAccessTokenExpiry(now);

        return Jwts.builder()
                .issuer(jwtProperties.issuer())
                .subject(user.userId().toString())
                .claim(CLAIM_CENTRE_ID, user.centreId().toString())
                .claim(CLAIM_ROLE, user.role())
                .claim(CLAIM_ACTIVE_IM, user.activeIm())
                .claim(CLAIM_LIMITED, user.limited())
                .issuedAt(Date.from(now))
                .expiration(Date.from(expiresAt))
                .signWith(signingKey)
                .compact();
    }

    @Override
    public Instant calculateAccessTokenExpiry(Instant issuedAt) {
        return issuedAt.plus(jwtProperties.accessTokenExpirationMinutes(), ChronoUnit.MINUTES);
    }

    @Override
    public Optional<AuthenticatedUser> parseAndValidate(String token) {
        try {
            Claims claims = Jwts.parser()
                    .verifyWith(signingKey)
                    .requireIssuer(jwtProperties.issuer())
                    .build()
                    .parseSignedClaims(token)
                    .getPayload();

            UUID userId = UUID.fromString(claims.getSubject());
            UUID centreId = UUID.fromString(claims.get(CLAIM_CENTRE_ID, String.class));
            String role = claims.get(CLAIM_ROLE, String.class);
            boolean activeIm = Boolean.TRUE.equals(claims.get(CLAIM_ACTIVE_IM, Boolean.class));
            boolean limited = Boolean.TRUE.equals(claims.get(CLAIM_LIMITED, Boolean.class));

            return Optional.of(new AuthenticatedUser(userId, centreId, role, activeIm, limited));
        } catch (JwtException | IllegalArgumentException ex) {
            return Optional.empty();
        }
    }
}
