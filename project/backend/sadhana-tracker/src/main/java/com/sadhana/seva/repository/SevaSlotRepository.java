package com.sadhana.seva.repository;

import com.sadhana.seva.entity.SevaSlot;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;
import java.util.UUID;

public interface SevaSlotRepository extends JpaRepository<SevaSlot, UUID> {

    Page<SevaSlot> findByCentreIdOrderByStartTimeAsc(UUID centreId, Pageable pageable);

    Page<SevaSlot> findByCentreIdAndActiveTrueOrderByStartTimeAsc(UUID centreId, Pageable pageable);

    Optional<SevaSlot> findByIdAndCentreId(UUID id, UUID centreId);
}
