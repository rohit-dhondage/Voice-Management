package com.sadhana.group.repository;

import com.sadhana.group.entity.SadhanaGroup;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface SadhanaGroupRepository extends JpaRepository<SadhanaGroup, UUID> {

    List<SadhanaGroup> findByActiveTrueOrderByDisplayOrderAsc();

    Optional<SadhanaGroup> findByIdAndActiveTrue(UUID id);

    Optional<SadhanaGroup> findByCodeIgnoreCase(String code);
}
