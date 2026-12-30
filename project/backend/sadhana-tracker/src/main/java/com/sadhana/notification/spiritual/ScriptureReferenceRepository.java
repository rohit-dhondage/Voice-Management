package com.sadhana.notification.spiritual;

import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;
import java.util.UUID;

public interface ScriptureReferenceRepository extends JpaRepository<ScriptureReference, UUID> {
    Optional<ScriptureReference> findByRefCode(String refCode);
}
