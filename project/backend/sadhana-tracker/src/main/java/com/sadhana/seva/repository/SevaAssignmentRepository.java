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
            LEFT JOIN FETCH a.slot
            WHERE a.id = :id
            """)
    Optional<SevaAssignment> findWithSlotById(@Param("id") UUID id);

    @Query("""
            SELECT a FROM SevaAssignment a
            LEFT JOIN FETCH a.slot
            WHERE a.centreId = :centreId
              AND a.assignmentDate BETWEEN :weekStart AND :weekEnd
              AND a.status <> 'RELEASED'
            ORDER BY a.assignmentDate ASC
            """)
    List<SevaAssignment> findWeeklyRoster(
            @Param("centreId") UUID centreId,
            @Param("weekStart") LocalDate weekStart,
            @Param("weekEnd") LocalDate weekEnd);

    long countBySlotIdAndAssignmentDateAndStatusIn(
            UUID slotId, LocalDate assignmentDate, Collection<SevaAssignmentStatus> statuses);

    boolean existsByDevoteeIdAndAssignmentDateGreaterThanEqualAndStatusNot(
            UUID devoteeId, LocalDate date, SevaAssignmentStatus status);

    List<SevaAssignment> findByCentreIdAndAssignmentDateBetweenAndStatusNot(
            UUID centreId, LocalDate start, LocalDate end, SevaAssignmentStatus status);

    List<SevaAssignment> findByCentreIdAndAssignmentDateAndStatusNot(
            UUID centreId, LocalDate date, SevaAssignmentStatus status);

    List<SevaAssignment> findByDevoteeIdAndAssignmentDateBetweenAndStatusNot(
            UUID devoteeId, LocalDate start, LocalDate end, SevaAssignmentStatus status);

    long countBySevaIdAndAssignmentDateAndStatusNot(
            UUID sevaId, LocalDate date, SevaAssignmentStatus status);

    boolean existsByDevoteeIdAndSevaIdAndAssignmentDateAndStatusNot(
            UUID devoteeId, UUID sevaId, LocalDate date, SevaAssignmentStatus status);

    List<SevaAssignment> findBySevaIdAndAssignmentDateGreaterThanEqualAndStatusNot(
            UUID sevaId, LocalDate date, SevaAssignmentStatus status);
}
