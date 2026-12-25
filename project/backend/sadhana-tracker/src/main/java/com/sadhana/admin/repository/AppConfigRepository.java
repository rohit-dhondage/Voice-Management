package com.sadhana.admin.repository;

import com.sadhana.admin.entity.AppConfigEntity;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;
import java.util.UUID;

public interface AppConfigRepository extends JpaRepository<AppConfigEntity, UUID> {
    Optional<AppConfigEntity> findByConfigKey(String configKey);
}
