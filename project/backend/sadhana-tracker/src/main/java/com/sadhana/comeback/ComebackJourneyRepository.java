package com.sadhana.comeback;

import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface ComebackJourneyRepository extends JpaRepository<ComebackJourney, UUID> {

    Optional<ComebackJourney> findFirstByUserIdAndStatusInOrderByStartedAtDesc(
            UUID userId, List<ComebackStatus> statuses);

    List<ComebackJourney> findByUserIdOrderByStartedAtDesc(UUID userId);
}
