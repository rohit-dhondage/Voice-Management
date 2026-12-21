package com.sadhana.seva.repository;

import com.sadhana.seva.entity.SevaCompletionReport;
import com.sadhana.seva.entity.SevaVerificationStatus;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Collection;
import java.util.Optional;
import java.util.UUID;

public interface SevaCompletionReportRepository extends JpaRepository<SevaCompletionReport, UUID> {

    Page<SevaCompletionReport> findByDevoteeIdOrderByReportedAtDesc(UUID devoteeId, Pageable pageable);

    Page<SevaCompletionReport> findByCentreIdAndVerificationStatusInOrderByReportedAtAsc(
            UUID centreId, Collection<SevaVerificationStatus> statuses, Pageable pageable);

    long countByCentreIdAndVerificationStatusIn(
            UUID centreId, Collection<SevaVerificationStatus> statuses);

    Optional<SevaCompletionReport> findByAssignmentId(UUID assignmentId);
}
