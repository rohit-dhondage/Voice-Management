package com.sadhana.seva.repository;

import com.sadhana.seva.entity.SevaAuditHistory;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.UUID;

public interface SevaAuditHistoryRepository extends JpaRepository<SevaAuditHistory, UUID> {

    List<SevaAuditHistory> findByEntityTypeAndEntityIdOrderByCreatedAtDesc(String entityType, UUID entityId);
}
