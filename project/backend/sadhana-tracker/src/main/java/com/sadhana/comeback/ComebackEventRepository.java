package com.sadhana.comeback;

import org.springframework.data.jpa.repository.JpaRepository;

import java.util.UUID;

public interface ComebackEventRepository extends JpaRepository<ComebackEvent, UUID> {
}
