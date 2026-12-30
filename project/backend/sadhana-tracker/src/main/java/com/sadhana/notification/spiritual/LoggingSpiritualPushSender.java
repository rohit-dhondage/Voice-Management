package com.sadhana.notification.spiritual;

import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;

import java.util.List;
import java.util.UUID;

/**
 * Safe default push sender that logs dispatches without requiring Firebase
 * credentials in dev/test environments.
 */
@Slf4j
@Component
public class LoggingSpiritualPushSender implements SpiritualPushSender {

    @Override
    public void send(
            UUID userId,
            List<String> fcmTokens,
            String title,
            String body,
            String deepLinkRoute,
            UUID historyId
    ) {
        log.info("[SPIRITUAL-PUSH] userId={} tokens={} historyId={} route={} title=\"{}\"",
                userId, fcmTokens.size(), historyId, deepLinkRoute, title);
    }
}
