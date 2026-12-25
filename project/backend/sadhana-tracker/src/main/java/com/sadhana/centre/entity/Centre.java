package com.sadhana.centre.entity;

import com.sadhana.common.entity.BaseAuditEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.util.UUID;

/**
 * Represents an independent VOICE centre (e.g. GGD VOICE, Narhe Youth Center).
 */
@Getter
@Setter
@NoArgsConstructor
@Entity
@Table(name = "centres")
public class Centre extends BaseAuditEntity {

    @Column(name = "code", nullable = false, unique = true, length = 16)
    private String code;

    @Column(name = "name", nullable = false, length = 120)
    private String name;

    @Column(name = "city", length = 80)
    private String city;

    @Column(name = "active", nullable = false)
    private boolean active = true;

    @Column(name = "member_sequence", nullable = false)
    private long memberSequence = 0L;

    @Column(name = "head_preacher_id")
    private UUID headPreacherId;

    public Centre(String code, String name, String city) {
        this.code = code;
        this.name = name;
        this.city = city;
        this.active = true;
        this.memberSequence = 0L;
    }

    /**
     * Generates the next permanent centre-prefixed Member ID (e.g. GGD-00001).
     */
    public String allocateNextMemberId() {
        this.memberSequence += 1;
        return String.format("%s-%05d", this.code, this.memberSequence);
    }
}
