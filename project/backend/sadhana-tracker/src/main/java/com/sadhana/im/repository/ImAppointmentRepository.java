package com.sadhana.im.repository;

import com.sadhana.im.entity.ImAppointment;
import com.sadhana.im.entity.ImAppointmentStatus;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;
import java.util.UUID;

public interface ImAppointmentRepository extends JpaRepository<ImAppointment, UUID> {

    Optional<ImAppointment> findByCentreIdAndStatus(UUID centreId, ImAppointmentStatus status);

    boolean existsByCentreIdAndStatus(UUID centreId, ImAppointmentStatus status);

    Page<ImAppointment> findByCentreIdOrderByStartedAtDesc(UUID centreId, Pageable pageable);
}
