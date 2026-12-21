package com.sadhana.notification.entity;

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
@Table(name = "notifications")
public class Notification extends BaseAuditEntity {

    @Column(name = "user_id", nullable = false)
    private UUID userId;

    @Column(name = "title", nullable = false, length = 160)
    private String title;

    @Column(name = "body", nullable = false, length = 1000)
    private String body;

    @Column(name = "type", nullable = false, length = 64)
    private String type;

    @Column(name = "is_read", nullable = false)
    private boolean read = false;

    @Column(name = "mandatory", nullable = false)
    private boolean mandatory = false;

    public Notification(UUID userId, String title, String body, String type, boolean mandatory) {
        this.userId = userId;
        this.title = title;
        this.body = body;
        this.type = type;
        this.mandatory = mandatory;
        this.read = false;
    }
}
