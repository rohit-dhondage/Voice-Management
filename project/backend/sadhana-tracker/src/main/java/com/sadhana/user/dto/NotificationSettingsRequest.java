package com.sadhana.user.dto;

import jakarta.validation.constraints.NotNull;

/**
 * Request payload for toggling the user's daily 9 PM IST Sadhana reminder.
 */
public record NotificationSettingsRequest(
        @NotNull(message = "dailySadhanaReminderEnabled is required")
        Boolean dailySadhanaReminderEnabled
) {
}
