package com.sadhana.seva.repository;

import com.sadhana.seva.entity.SevaCatalogueItem;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;
import java.util.UUID;

public interface SevaCatalogueRepository extends JpaRepository<SevaCatalogueItem, UUID> {

    Page<SevaCatalogueItem> findByCentreIdAndActiveTrueOrderByNameAsc(UUID centreId, Pageable pageable);

    Optional<SevaCatalogueItem> findByIdAndCentreIdAndActiveTrue(UUID id, UUID centreId);
}
