package com.sadhana.notification.spiritual;

import com.sadhana.common.entity.BaseAuditEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

/**
 * Verified or pending scripture reference — strictly separated from paraphrased
 * notification copy so AI/adapted messages are never misattributed as quotes.
 */
@Getter
@Setter
@NoArgsConstructor
@Entity
@Table(name = "scripture_references")
public class ScriptureReference extends BaseAuditEntity {

    @Column(name = "ref_code", nullable = false, unique = true, length = 32)
    private String refCode;

    @Column(name = "book_name", nullable = false, length = 120)
    private String bookName;

    @Column(name = "chapter_number")
    private Integer chapterNumber;

    @Column(name = "verse_number", nullable = false, length = 32)
    private String verseNumber;

    @Column(name = "original_text", columnDefinition = "TEXT")
    private String originalText;

    @Column(name = "transliteration", columnDefinition = "TEXT")
    private String transliteration;

    @Column(name = "translation", columnDefinition = "TEXT")
    private String translation;

    @Column(name = "source_url", length = 300)
    private String sourceUrl;

    @Column(name = "spiritual_theme", length = 240)
    private String spiritualTheme;

    @Column(name = "verification_status", nullable = false, length = 32)
    private String verificationStatus = "PENDING_HUMAN_REVIEW";
}
