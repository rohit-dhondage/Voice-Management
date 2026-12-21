package com.sadhana.seva.repository;

import com.sadhana.seva.entity.SevaRequest;
import com.sadhana.seva.entity.SevaRequestStatus;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.UUID;

public interface SevaRequestRepository extends JpaRepository<SevaRequest, UUID> {

    Page<SevaRequest> findByDevoteeIdOrderByCreatedAtDesc(UUID devoteeId, Pageable pageable);

    Page<SevaRequest> findByCentreIdOrderByCreatedAtAsc(UUID centreId, Pageable pageable);

    Page<SevaRequest> findByCentreIdAndStatusOrderByCreatedAtAsc(
            UUID centreId, SevaRequestStatus status, Pageable pageable);

    long countByCentreIdAndStatus(UUID centreId, SevaRequestStatus status);
}
