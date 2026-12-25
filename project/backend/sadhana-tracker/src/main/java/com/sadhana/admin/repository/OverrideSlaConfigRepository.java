package com.sadhana.admin.repository;

import com.sadhana.admin.entity.OverrideSlaConfig;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;
import java.util.UUID;

public interface OverrideSlaConfigRepository extends JpaRepository<OverrideSlaConfig, UUID> {
    Optional<OverrideSlaConfig> findByRequestType(String requestType);
}
