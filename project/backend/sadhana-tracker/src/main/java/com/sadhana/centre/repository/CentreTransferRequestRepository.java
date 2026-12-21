package com.sadhana.centre.repository;

import com.sadhana.centre.entity.CentreTransferRequest;
import com.sadhana.centre.entity.CentreTransferStatus;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.Collection;
import java.util.Optional;
import java.util.UUID;

public interface CentreTransferRequestRepository extends JpaRepository<CentreTransferRequest, UUID> {

    boolean existsByUserIdAndStatusIn(UUID userId, Collection<CentreTransferStatus> statuses);

    Page<CentreTransferRequest> findByUserIdOrderByCreatedAtDesc(UUID userId, Pageable pageable);

    @Query("""
            SELECT r FROM CentreTransferRequest r
            WHERE (r.status = 'PENDING_CURRENT_COUNSELLOR' AND r.currentCounsellorId = :preacherId)
               OR (r.status = 'PENDING_DESTINATION_PREACHER' AND r.destinationCentre.id = :centreId)
            ORDER BY r.createdAt ASC
            """)
    Page<CentreTransferRequest> findPendingForPreacher(
            @Param("preacherId") UUID preacherId,
            @Param("centreId") UUID centreId,
            Pageable pageable);

    @Query("""
            SELECT r FROM CentreTransferRequest r
            JOIN FETCH r.user
            JOIN FETCH r.sourceCentre
            JOIN FETCH r.destinationCentre
            WHERE r.id = :id
            """)
    Optional<CentreTransferRequest> findWithDetailsById(@Param("id") UUID id);
}
