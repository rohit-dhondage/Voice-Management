package com.sadhana.seva.entity;

import com.sadhana.common.entity.BaseAuditEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.util.UUID;

@Getter
@Setter
@NoArgsConstructor
@Entity
@Table(name = "seva_slots")
public class SevaSlot extends BaseAuditEntity {

    @Column(name = "centre_id", nullable = false)
    private UUID centreId;

    @Column(name = "name", nullable = false, length = 80)
    private String name;

    @Column(name = "start_time", nullable = false, length = 10)
    private String startTime;

    @Column(name = "end_time", nullable = false, length = 10)
    private String endTime;

    @Column(name = "capacity", nullable = false)
    private int capacity = 1;

    @Column(name = "active", nullable = false)
    private boolean active = true;

    public SevaSlot(UUID centreId, String name, String startTime, String endTime, int capacity) {
        this.centreId = centreId;
        this.name = name;
        this.startTime = startTime;
        this.endTime = endTime;
        this.capacity = capacity;
        this.active = true;
    }
}
