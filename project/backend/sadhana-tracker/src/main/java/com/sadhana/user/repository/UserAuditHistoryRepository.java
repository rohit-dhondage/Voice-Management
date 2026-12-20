package com.sadhana.user.repository;

import com.sadhana.user.entity.UserAuditHistory;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.UUID;

public interface UserAuditHistoryRepository extends JpaRepository<UserAuditHistory, UUID> {

    Page<UserAuditHistory> findByUserIdOrderByCreatedAtDesc(UUID userId, Pageable pageable);
}
