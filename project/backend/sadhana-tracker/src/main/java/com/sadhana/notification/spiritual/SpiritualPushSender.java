package com.sadhana.notification.spiritual;

import java.util.List;
import java.util.UUID;

/**
 * Abstraction for delivering a spiritual encouragement push notification to
 * a user's registered devices. Plug in Firebase Admin SDK when credentials are
 * configured on the server; dev/test uses {@link LoggingSpiritualPushSender}.
 */
public interface SpiritualPushSender {
    void send(UUID userId, List<String> fcmTokens, String title, String body, String deepLinkRoute, UUID historyId);
}
