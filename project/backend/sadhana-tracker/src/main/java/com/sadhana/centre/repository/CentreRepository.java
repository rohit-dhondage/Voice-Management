package com.sadhana.centre.repository;

import com.sadhana.centre.entity.Centre;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;
import java.util.UUID;

public interface CentreRepository extends JpaRepository<Centre, UUID> {

    Page<Centre> findByActiveTrueOrderByNameAsc(Pageable pageable);

    Optional<Centre> findByIdAndActiveTrue(UUID id);

    boolean existsByCodeIgnoreCase(String code);

    Optional<Centre> findByCodeIgnoreCase(String code);
}
