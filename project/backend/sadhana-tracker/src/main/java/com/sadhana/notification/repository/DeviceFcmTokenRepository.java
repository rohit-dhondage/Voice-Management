package com.sadhana.notification.repository;

import com.sadhana.notification.entity.DeviceFcmToken;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface DeviceFcmTokenRepository extends JpaRepository<DeviceFcmToken, UUID> {

    List<DeviceFcmToken> findByUserId(UUID userId);

    Optional<DeviceFcmToken> findByToken(String token);

    void deleteByUserIdAndToken(UUID userId, String token);

    void deleteByUserId(UUID userId);
}
