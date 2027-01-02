package com.sadhana.morningprogram.repository;

import com.sadhana.morningprogram.entity.MpActivity;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface MpActivityRepository extends JpaRepository<MpActivity, UUID> {
    List<MpActivity> findByCentreIdAndActiveTrueOrderByDisplayOrderAsc(UUID centreId);

    List<MpActivity> findByCentreIdOrderByDisplayOrderAsc(UUID centreId);

    Optional<MpActivity> findByIdAndCentreId(UUID id, UUID centreId);

    boolean existsByCentreIdAndCodeIgnoreCase(UUID centreId, String code);
}
