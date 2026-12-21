package com.sadhana.counsellor.repository;

import com.sadhana.counsellor.entity.CounsellorChangeRequest;
import com.sadhana.counsellor.entity.CounsellorChangeStatus;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.Optional;
import java.util.UUID;

public interface CounsellorChangeRequestRepository extends JpaRepository<CounsellorChangeRequest, UUID> {

    boolean existsByDevoteeIdAndStatus(UUID devoteeId, CounsellorChangeStatus status);

    Page<CounsellorChangeRequest> findByDevoteeIdOrderByCreatedAtDesc(UUID devoteeId, Pageable pageable);

    Page<CounsellorChangeRequest> findByCurrentCounsellorIdAndStatusOrderByCreatedAtAsc(
            UUID currentCounsellorId, CounsellorChangeStatus status, Pageable pageable);

    @Query("""
            SELECT c FROM CounsellorChangeRequest c
            JOIN FETCH c.devotee
            JOIN FETCH c.currentCounsellor
            JOIN FETCH c.requestedCounsellor
            WHERE c.id = :id
            """)
    Optional<CounsellorChangeRequest> findWithDetailsById(@Param("id") UUID id);
}
