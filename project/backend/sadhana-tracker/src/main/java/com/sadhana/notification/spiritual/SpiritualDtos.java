package com.sadhana.notification.spiritual;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;

import java.time.Instant;
import java.time.LocalTime;
import java.util.List;
import java.util.UUID;

public final class SpiritualDtos {

    private SpiritualDtos() {}

    public record PreferenceResponse(
            boolean enabled,
            List<String> enabledCategories,
            int dailyLimit,
            boolean autoAdaptFromActivity,
            LocalTime quietHoursStart,
            LocalTime quietHoursEnd,
            String timezone,
            String languageCode
    ) {}

    public record PreferenceUpdateRequest(
            @NotNull Boolean enabled,
            List<String> enabledCategories,
            @Min(1) @Max(5) int dailyLimit,
            boolean autoAdaptFromActivity,
            @NotNull LocalTime quietHoursStart,
            @NotNull LocalTime quietHoursEnd,
            String timezone,
            String languageCode
    ) {}

    public record HistoryItemResponse(
            UUID id,
            String category,
            UUID scriptureId,
            String title,
            String body,
            Instant sentAt,
            Instant openedAt,
            boolean actionTaken,
            String deliveryStatus
    ) {}

    public record ScriptureDto(
            UUID id,
            String refCode,
            String bookName,
            Integer chapterNumber,
            String verseNumber,
            String originalText,
            String transliteration,
            String translation,
            String sourceUrl,
            String spiritualTheme,
            String verificationStatus
    ) {}

    public record DetailResponse(
            UUID id,
            String category,
            String title,
            String body,
            String spiritualExplanation,
            String suggestedActionLabel,
            String suggestedActionRoute,
            String tone,
            Instant sentAt,
            Instant openedAt,
            boolean actionTaken,
            ScriptureDto scripture
    ) {}
}
