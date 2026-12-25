package com.sadhana.seva.repository;

import com.sadhana.seva.entity.SevaReplacementRequest;
import com.sadhana.seva.entity.SevaReplacementStatus;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.UUID;

public interface SevaReplacementRequestRepository extends JpaRepository<SevaReplacementRequest, UUID> {

    boolean existsByAssignmentIdAndStatus(UUID assignmentId, SevaReplacementStatus status);

    List<SevaReplacementRequest> findByAssignmentIdAndStatus(UUID assignmentId, SevaReplacementStatus status);

    Page<SevaReplacementRequest> findByTargetUserIdOrderByCreatedAtDesc(UUID targetUserId, Pageable pageable);

    Page<SevaReplacementRequest> findByRequesterIdOrderByCreatedAtDesc(UUID requesterId, Pageable pageable);
}
