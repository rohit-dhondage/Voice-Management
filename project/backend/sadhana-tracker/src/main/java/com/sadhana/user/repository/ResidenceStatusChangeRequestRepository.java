package com.sadhana.user.repository;

import com.sadhana.user.entity.ResidenceStatusChangeRequest;
import com.sadhana.user.entity.ResidenceStatusChangeStatus;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.Optional;
import java.util.UUID;

public interface ResidenceStatusChangeRequestRepository extends JpaRepository<ResidenceStatusChangeRequest, UUID> {

    boolean existsByUserIdAndStatus(UUID userId, ResidenceStatusChangeStatus status);

    Page<ResidenceStatusChangeRequest> findByUserIdOrderByCreatedAtDesc(UUID userId, Pageable pageable);

    Page<ResidenceStatusChangeRequest> findByCounsellorIdAndStatusOrderByCreatedAtAsc(
            UUID counsellorId, ResidenceStatusChangeStatus status, Pageable pageable);

    @Query("""
            SELECT r FROM ResidenceStatusChangeRequest r
            JOIN FETCH r.user
            WHERE r.id = :id
            """)
    Optional<ResidenceStatusChangeRequest> findWithUserById(@Param("id") UUID id);
}
