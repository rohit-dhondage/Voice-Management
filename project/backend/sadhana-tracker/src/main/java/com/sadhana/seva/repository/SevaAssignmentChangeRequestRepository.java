package com.sadhana.seva.repository;

import com.sadhana.seva.entity.SevaAssignmentChangeRequest;
import com.sadhana.seva.entity.SevaChangeRequestStatus;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.UUID;

public interface SevaAssignmentChangeRequestRepository extends JpaRepository<SevaAssignmentChangeRequest, UUID> {

    Page<SevaAssignmentChangeRequest> findByCentreIdAndStatusOrderByCreatedAtAsc(
            UUID centreId, SevaChangeRequestStatus status, Pageable pageable);

    Page<SevaAssignmentChangeRequest> findByCentreIdOrderByCreatedAtDesc(UUID centreId, Pageable pageable);

    long countByCentreIdAndStatus(UUID centreId, SevaChangeRequestStatus status);
}
