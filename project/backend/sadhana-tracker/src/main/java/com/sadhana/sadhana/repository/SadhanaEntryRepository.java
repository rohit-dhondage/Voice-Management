package com.sadhana.sadhana.repository;

import com.sadhana.sadhana.entity.SadhanaEntry;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface SadhanaEntryRepository extends JpaRepository<SadhanaEntry, UUID> {

    boolean existsByUserIdAndEntryDate(UUID userId, LocalDate entryDate);

    @Query("""
            SELECT DISTINCT e FROM SadhanaEntry e
            LEFT JOIN FETCH e.activities
            WHERE e.id = :id
            """)
    Optional<SadhanaEntry> findWithActivitiesById(@Param("id") UUID id);

    @Query("""
            SELECT DISTINCT e FROM SadhanaEntry e
            LEFT JOIN FETCH e.activities
            WHERE e.userId = :userId AND e.weekStartDate = :weekStartDate
            ORDER BY e.entryDate ASC
            """)
    List<SadhanaEntry> findWeekEntriesWithActivities(
            @Param("userId") UUID userId, @Param("weekStartDate") LocalDate weekStartDate);

    Page<SadhanaEntry> findByUserIdAndEntryDateBetweenOrderByEntryDateDesc(
            UUID userId, LocalDate fromDate, LocalDate toDate, Pageable pageable);

    Page<SadhanaEntry> findByUserIdOrderByEntryDateDesc(UUID userId, Pageable pageable);

    List<SadhanaEntry> findByUserIdOrderByEntryDateAsc(UUID userId);

    @Query("""
            SELECT DISTINCT e FROM SadhanaEntry e
            LEFT JOIN FETCH e.activities
            WHERE e.userId = :userId AND e.entryDate BETWEEN :fromDate AND :toDate
            ORDER BY e.entryDate ASC
            """)
    List<SadhanaEntry> findWithActivitiesByUserIdAndEntryDateBetweenOrderByEntryDateAsc(
            @Param("userId") UUID userId,
            @Param("fromDate") LocalDate fromDate,
            @Param("toDate") LocalDate toDate);

    List<SadhanaEntry> findByLockedFalseAndWeekStartDateLessThanEqual(LocalDate weekStartCutoff);

    List<SadhanaEntry> findByLockedTrueAndEntryDateBetween(LocalDate fromDate, LocalDate toDate);

    List<SadhanaEntry> findByUserIdAndLockedTrueAndEntryDateBetween(
            UUID userId, LocalDate fromDate, LocalDate toDate);

    List<SadhanaEntry> findByCentreIdAndLockedTrueAndWeekStartDate(
            UUID centreId, LocalDate weekStartDate);

    List<SadhanaEntry> findByCentreIdAndLockedTrueAndEntryDateBetween(
            UUID centreId, LocalDate fromDate, LocalDate toDate);
}
