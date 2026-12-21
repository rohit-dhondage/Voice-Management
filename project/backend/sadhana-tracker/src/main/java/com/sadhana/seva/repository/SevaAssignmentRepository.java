package com.sadhana.seva.repository;

import com.sadhana.seva.entity.SevaAssignment;
import com.sadhana.seva.entity.SevaAssignmentStatus;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.LocalDate;
import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface SevaAssignmentRepository extends JpaRepository<SevaAssignment, UUID> {

    Page<SevaAssignment> findByDevoteeIdOrderByAssignmentDateDesc(UUID devoteeId, Pageable pageable);

    @Query("""
            SELECT a FROM SevaAssignment a
            JOIN FETCH a.slot
            WHERE a.id = :id
            """)
    Optional<SevaAssignment> findWithSlotById(@Param("id") UUID id);

    @Query("""
            SELECT a FROM SevaAssignment a
            JOIN FETCH a.slot
            WHERE a.centreId = :centreId
              AND a.assignmentDate BETWEEN :weekStart AND :weekEnd
              AND a.status <> 'CANCELLED'
            ORDER BY a.assignmentDate ASC
            """)
    List<SevaAssignment> findWeeklyRoster(
            @Param("centreId") UUID centreId,
            @Param("weekStart") LocalDate weekStart,
            @Param("weekEnd") LocalDate weekEnd);

    long countBySlotIdAndAssignmentDateAndStatusIn(
            UUID slotId, LocalDate assignmentDate, Collection<SevaAssignmentStatus> statuses);
}
