package com.sadhana.registration.repository;

import com.sadhana.registration.entity.RegistrationRequest;
import com.sadhana.registration.entity.RegistrationStatus;
import com.sadhana.registration.entity.RegistrationType;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.Optional;
import java.util.UUID;

public interface RegistrationRequestRepository extends JpaRepository<RegistrationRequest, UUID> {

    Optional<RegistrationRequest> findByUserId(UUID userId);

    @Query("""
            SELECT r FROM RegistrationRequest r
            JOIN FETCH r.user u
            JOIN FETCH r.centre c
            LEFT JOIN FETCH u.group
            WHERE r.id = :id
            """)
    Optional<RegistrationRequest> findWithDetailsById(@Param("id") UUID id);

    Page<RegistrationRequest> findByCentreIdAndRegistrationTypeAndStatusOrderBySubmittedAtAsc(
            UUID centreId, RegistrationType registrationType, RegistrationStatus status, Pageable pageable);

    Page<RegistrationRequest> findByRegistrationTypeAndStatusOrderBySubmittedAtAsc(
            RegistrationType registrationType, RegistrationStatus status, Pageable pageable);

    long countByCentreIdAndRegistrationTypeAndStatus(
            UUID centreId, RegistrationType registrationType, RegistrationStatus status);
}
