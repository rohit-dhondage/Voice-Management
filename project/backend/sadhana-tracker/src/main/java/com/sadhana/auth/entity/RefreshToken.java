package com.sadhana.auth.entity;

import com.sadhana.common.entity.BaseAuditEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.time.Instant;
import java.util.UUID;

/**
 * Persistent refresh token session.
 * Confirmed rule: refresh tokens do not expire by time; they remain valid until
 * explicitly revoked via /auth/logout.
 */
@Getter
@Setter
@NoArgsConstructor
@Entity
@Table(name = "refresh_tokens")
public class RefreshToken extends BaseAuditEntity {

    @Column(name = "user_id", nullable = false)
    private UUID userId;

    @Column(name = "token_hash", nullable = false, unique = true, length = 128)
    private String tokenHash;

    @Column(name = "revoked", nullable = false)
    private boolean revoked = false;

    @Column(name = "revoked_at")
    private Instant revokedAt;

    public RefreshToken(UUID userId, String tokenHash) {
        this.userId = userId;
        this.tokenHash = tokenHash;
        this.revoked = false;
    }

    public void revoke(Instant when) {
        this.revoked = true;
        this.revokedAt = when;
    }
}
