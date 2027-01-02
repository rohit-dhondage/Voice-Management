package com.sadhana.morningprogram.repository;

import com.sadhana.morningprogram.entity.MpAppointment;
import com.sadhana.morningprogram.entity.MpAppointmentStatus;
import com.sadhana.morningprogram.entity.MpAppointmentType;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface MpAppointmentRepository extends JpaRepository<MpAppointment, UUID> {
    List<MpAppointment> findByCentreIdAndStatus(UUID centreId, MpAppointmentStatus status);

    Optional<MpAppointment> findByCentreIdAndAppointmentTypeAndStatus(
            UUID centreId,
            MpAppointmentType appointmentType,
            MpAppointmentStatus status
    );

    Optional<MpAppointment> findByDevoteeIdAndStatus(UUID devoteeId, MpAppointmentStatus status);

    boolean existsByDevoteeIdAndStatus(UUID devoteeId, MpAppointmentStatus status);

    Page<MpAppointment> findByCentreIdOrderByStartedAtDesc(UUID centreId, Pageable pageable);
}
