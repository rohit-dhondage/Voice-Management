package com.sadhana.morningprogram.repository;

import com.sadhana.morningprogram.entity.MpNotificationLog;
import org.springframework.data.jpa.repository.JpaRepository;

import java.time.LocalDate;
import java.util.Optional;
import java.util.UUID;

public interface MpNotificationLogRepository extends JpaRepository<MpNotificationLog, UUID> {
    boolean existsByDevoteeIdAndAttendanceDate(UUID devoteeId, LocalDate attendanceDate);

    Optional<MpNotificationLog> findFirstByDevoteeIdAndCategoryOrderByCreatedAtDesc(
            UUID devoteeId,
            String category
    );
}
