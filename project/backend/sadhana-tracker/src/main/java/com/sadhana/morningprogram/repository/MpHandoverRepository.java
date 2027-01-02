package com.sadhana.morningprogram.repository;

import com.sadhana.morningprogram.entity.MpHandover;
import com.sadhana.morningprogram.entity.MpHandoverStatus;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface MpHandoverRepository extends JpaRepository<MpHandover, UUID> {
    List<MpHandover> findByCentreIdOrderByCreatedAtDesc(UUID centreId);

    Optional<MpHandover> findFirstByCentreIdAndStatusOrderByCreatedAtDesc(
            UUID centreId,
            MpHandoverStatus status
    );

    boolean existsByToDevoteeIdAndStatus(UUID toDevoteeId, MpHandoverStatus status);
}
