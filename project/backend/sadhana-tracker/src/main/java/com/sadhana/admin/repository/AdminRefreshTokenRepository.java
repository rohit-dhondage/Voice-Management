package com.sadhana.admin.repository;

import com.sadhana.admin.entity.AdminRefreshToken;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;
import java.util.UUID;

public interface AdminRefreshTokenRepository extends JpaRepository<AdminRefreshToken, UUID> {
    Optional<AdminRefreshToken> findByTokenHashAndRevokedFalse(String tokenHash);
    Optional<AdminRefreshToken> findByTokenHash(String tokenHash);
}
