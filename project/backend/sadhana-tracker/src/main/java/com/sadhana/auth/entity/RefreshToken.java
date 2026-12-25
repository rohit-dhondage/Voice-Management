package com.sadhana.auth.entity;

import com.sadhana.common.entity.BaseAuditEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.UUID;

/**
 * Persistent refresh token session with 90-day sliding expiry.
 */
@Getter
@Setter
@NoArgsConstructor
@Entity
@Table(name = "refresh_tokens")
public class RefreshToken extends BaseAuditEntity {

    public static final long SLIDING_EXPIRY_DAYS = 90L;

    @Column(name = "user_id", nullable = false)
    private UUID userId;

    @Column(name = "token_hash", nullable = false, unique = true, length = 128)
    private String tokenHash;

    @Column(name = "expires_at")
    private Instant expiresAt;

    @Column(name = "last_used_at")
    private Instant lastUsedAt;

    @Column(name = "revoked", nullable = false)
    private boolean revoked = false;

    @Column(name = "revoked_at")
    private Instant revokedAt;

    public RefreshToken(UUID userId, String tokenHash) {
        Instant now = Instant.now();
        this.userId = userId;
        this.tokenHash = tokenHash;
        this.lastUsedAt = now;
        this.expiresAt = now.plus(SLIDING_EXPIRY_DAYS, ChronoUnit.DAYS);
        this.revoked = false;
    }

    public void slideExpiry(Instant now) {
        this.lastUsedAt = now;
        this.expiresAt = now.plus(SLIDING_EXPIRY_DAYS, ChronoUnit.DAYS);
    }

    public void revoke(Instant when) {
        this.revoked = true;
        this.revokedAt = when;
    }
}
