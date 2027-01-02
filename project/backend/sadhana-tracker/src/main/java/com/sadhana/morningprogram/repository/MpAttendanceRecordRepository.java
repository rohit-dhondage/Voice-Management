package com.sadhana.morningprogram.repository;

import com.sadhana.morningprogram.entity.MpAttendanceRecord;
import org.springframework.data.jpa.repository.JpaRepository;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface MpAttendanceRecordRepository extends JpaRepository<MpAttendanceRecord, UUID> {
    List<MpAttendanceRecord> findByCentreIdAndAttendanceDate(UUID centreId, LocalDate date);

    List<MpAttendanceRecord> findByCentreIdAndAttendanceDateBetween(
            UUID centreId,
            LocalDate startDate,
            LocalDate endDate
    );

    List<MpAttendanceRecord> findByDevoteeIdAndAttendanceDateBetweenOrderByAttendanceDateDesc(
            UUID devoteeId,
            LocalDate startDate,
            LocalDate endDate
    );

    Optional<MpAttendanceRecord> findByCentreIdAndDevoteeIdAndActivityIdAndAttendanceDate(
            UUID centreId,
            UUID devoteeId,
            UUID activityId,
            LocalDate attendanceDate
    );
}
