package com.sadhana.notification.spiritual;

import com.sadhana.notification.spiritual.SpiritualNotificationEngine.SignalInput;
import org.junit.jupiter.api.Test;

import java.lang.reflect.Field;
import java.time.Instant;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.time.temporal.ChronoUnit;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

class SpiritualNotificationEngineTest {

    private final SpiritualNotificationEngine engine = new SpiritualNotificationEngine();
    private final LocalDateTime afternoon = LocalDateTime.of(2026, 12, 30, 14, 0);
    private final Instant nowUtc = Instant.parse("2026-12-30T08:30:00Z");

    @Test
    void returnsEmptyWhenMasterSwitchDisabled() throws Exception {
        SpiritualNotificationPreference prefs = new SpiritualNotificationPreference();
        prefs.setEnabled(false);

        Optional<SpiritualNotificationTemplate> picked = engine.selectNext(
                new SignalInput(3, 0, 0, false, 0, false, null, null),
                prefs, List.of(), List.of(template(SpiritualCategory.MISSING_DAYS, "t1")),
                afternoon, nowUtc, 0);

        assertTrue(picked.isEmpty());
    }

    @Test
    void neverBypassesDisabledCategory() throws Exception {
        SpiritualNotificationPreference prefs = new SpiritualNotificationPreference();
        prefs.setEnabledCategoriesCsv("PRIDE");

        Optional<SpiritualNotificationTemplate> picked = engine.selectNext(
                new SignalInput(3, 0, 0, false, 0, false, null, null),
                prefs, List.of(), List.of(
                        template(SpiritualCategory.MISSING_DAYS, "t1"),
                        template(SpiritualCategory.PRIDE, "t2")),
                afternoon, nowUtc, 0);

        assertTrue(picked.isEmpty());
    }

    @Test
    void respectsAdaptiveQuietHours() throws Exception {
        SpiritualNotificationPreference prefs = new SpiritualNotificationPreference();
        prefs.setAutoAdaptFromActivity(true);
        SignalInput signals = new SignalInput(
                3, 0, 0, false, 0, false, LocalTime.of(21, 0), LocalTime.of(4, 0));
        List<SpiritualNotificationTemplate> lib = List.of(template(SpiritualCategory.MISSING_DAYS, "t1"));

        assertTrue(engine.selectNext(signals, prefs, List.of(), lib,
                LocalDateTime.of(2026, 12, 30, 22, 30), nowUtc, 0).isEmpty());
        assertTrue(engine.selectNext(signals, prefs, List.of(), lib,
                LocalDateTime.of(2026, 12, 30, 10, 0), nowUtc, 0).isPresent());
    }

    @Test
    void respectsDailyLimit() throws Exception {
        SpiritualNotificationPreference prefs = new SpiritualNotificationPreference();
        prefs.setDailyLimit(1);

        assertTrue(engine.selectNext(
                new SignalInput(3, 0, 0, false, 0, false, null, null),
                prefs, List.of(), List.of(template(SpiritualCategory.MISSING_DAYS, "t1")),
                afternoon, nowUtc, 1).isEmpty());
    }

    @Test
    void prioritizesMissingDaysWhenMultipleSignalsQualify() throws Exception {
        SpiritualNotificationPreference prefs = new SpiritualNotificationPreference();
        List<SpiritualNotificationTemplate> lib = List.of(
                template(SpiritualCategory.PRIDE, "p1"),
                template(SpiritualCategory.OVERWHELMED, "o1"),
                template(SpiritualCategory.MISSING_DAYS, "m1"));

        Optional<SpiritualNotificationTemplate> picked = engine.selectNext(
                new SignalInput(3, 6, 2, true, 4, true, null, null),
                prefs, List.of(), lib, afternoon, nowUtc, 0);

        assertEquals("m1", picked.orElseThrow().getTemplateCode());
    }

    @Test
    void rotatesToLeastRecentlySentWhenAllSeen() throws Exception {
        SpiritualNotificationPreference prefs = new SpiritualNotificationPreference();
        SpiritualNotificationTemplate t1 = template(SpiritualCategory.GUILT, "g1");
        SpiritualNotificationTemplate t2 = template(SpiritualCategory.GUILT, "g2");

        SpiritualNotificationHistory h1 = new SpiritualNotificationHistory();
        h1.setTemplateId(t1.getId());
        h1.setSentAt(nowUtc.minus(3, ChronoUnit.DAYS));

        SpiritualNotificationHistory h2 = new SpiritualNotificationHistory();
        h2.setTemplateId(t2.getId());
        h2.setSentAt(nowUtc.minus(1, ChronoUnit.DAYS));

        Optional<SpiritualNotificationTemplate> picked = engine.selectNext(
                new SignalInput(0, 3, 0, false, 0, false, null, null),
                prefs, List.of(h1, h2), List.of(t1, t2), afternoon, nowUtc, 0);

        assertEquals("g1", picked.orElseThrow().getTemplateCode());
    }

    private SpiritualNotificationTemplate template(SpiritualCategory cat, String code) throws Exception {
        SpiritualNotificationTemplate t = new SpiritualNotificationTemplate();
        Field f = t.getClass().getSuperclass().getDeclaredField("id");
        f.setAccessible(true);
        f.set(t, UUID.randomUUID());
        t.setTemplateCode(code);
        t.setCategory(cat);
        t.setTitle("Title " + code);
        t.setBody("Body " + code);
        t.setApprovalStatus("APPROVED");
        t.setActive(true);
        return t;
    }
}
