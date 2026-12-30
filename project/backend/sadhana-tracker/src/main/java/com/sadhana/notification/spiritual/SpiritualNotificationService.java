package com.sadhana.notification.spiritual;

import com.sadhana.common.exception.ForbiddenOperationException;
import com.sadhana.common.exception.ResourceNotFoundException;
import com.sadhana.notification.entity.DeviceFcmToken;
import com.sadhana.notification.entity.Notification;
import com.sadhana.notification.repository.DeviceFcmTokenRepository;
import com.sadhana.notification.repository.NotificationRepository;
import com.sadhana.notification.spiritual.SpiritualDtos.DetailResponse;
import com.sadhana.notification.spiritual.SpiritualDtos.HistoryItemResponse;
import com.sadhana.notification.spiritual.SpiritualDtos.PreferenceResponse;
import com.sadhana.notification.spiritual.SpiritualDtos.PreferenceUpdateRequest;
import com.sadhana.notification.spiritual.SpiritualDtos.ScriptureDto;
import com.sadhana.notification.spiritual.SpiritualNotificationEngine.SignalInput;
import com.sadhana.sadhana.entity.SadhanaEntry;
import com.sadhana.sadhana.repository.SadhanaEntryRepository;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.time.ZoneId;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

@Service
public class SpiritualNotificationService {

    private final SpiritualNotificationPreferenceRepository preferenceRepository;
    private final SpiritualNotificationHistoryRepository historyRepository;
    private final SpiritualNotificationTemplateRepository templateRepository;
    private final ScriptureReferenceRepository scriptureRepository;
    private final SadhanaEntryRepository sadhanaEntryRepository;
    private final DeviceFcmTokenRepository tokenRepository;
    private final NotificationRepository notificationRepository;
    private final SpiritualNotificationEngine engine;
    private final SpiritualPushSender pushSender;

    public SpiritualNotificationService(
            SpiritualNotificationPreferenceRepository preferenceRepository,
            SpiritualNotificationHistoryRepository historyRepository,
            SpiritualNotificationTemplateRepository templateRepository,
            ScriptureReferenceRepository scriptureRepository,
            SadhanaEntryRepository sadhanaEntryRepository,
            DeviceFcmTokenRepository tokenRepository,
            NotificationRepository notificationRepository,
            SpiritualNotificationEngine engine,
            SpiritualPushSender pushSender
    ) {
        this.preferenceRepository = preferenceRepository;
        this.historyRepository = historyRepository;
        this.templateRepository = templateRepository;
        this.scriptureRepository = scriptureRepository;
        this.sadhanaEntryRepository = sadhanaEntryRepository;
        this.tokenRepository = tokenRepository;
        this.notificationRepository = notificationRepository;
        this.engine = engine;
        this.pushSender = pushSender;
    }

    @Transactional(readOnly = true)
    public PreferenceResponse getPreferences(UUID userId) {
        SpiritualNotificationPreference pref = preferenceRepository.findByUserId(userId)
                .orElseGet(() -> defaultPref(userId));
        return toPrefResponse(pref);
    }

    @Transactional
    public PreferenceResponse updatePreferences(UUID userId, PreferenceUpdateRequest req) {
        SpiritualNotificationPreference pref = preferenceRepository.findByUserId(userId)
                .orElseGet(() -> defaultPref(userId));
        pref.setEnabled(req.enabled());
        if (req.enabledCategories() != null) {
            pref.setEnabledCategoriesCsv(String.join(",", req.enabledCategories()));
        }
        pref.setDailyLimit(req.dailyLimit());
        pref.setAutoAdaptFromActivity(req.autoAdaptFromActivity());
        pref.setQuietHoursStart(req.quietHoursStart());
        pref.setQuietHoursEnd(req.quietHoursEnd());
        if (req.timezone() != null && !req.timezone().isBlank()) {
            pref.setTimezone(req.timezone().trim());
        }
        if (req.languageCode() != null && !req.languageCode().isBlank()) {
            pref.setLanguageCode(req.languageCode().trim());
        }
        return toPrefResponse(preferenceRepository.save(pref));
    }

    @Transactional(readOnly = true)
    public Page<HistoryItemResponse> getHistory(UUID userId, Pageable pageable) {
        return historyRepository.findByUserIdOrderBySentAtDesc(userId, pageable)
                .map(h -> new HistoryItemResponse(
                        h.getId(),
                        h.getCategory().name(),
                        h.getScriptureId(),
                        h.getTitle(),
                        h.getBody(),
                        h.getSentAt(),
                        h.getOpenedAt(),
                        h.isActionTaken(),
                        h.getDeliveryStatus()
                ));
    }

    @Transactional(readOnly = true)
    public DetailResponse getDetail(UUID userId, UUID historyId) {
        SpiritualNotificationHistory h = requireOwnedHistory(userId, historyId);
        SpiritualNotificationTemplate tpl = templateRepository.findById(h.getTemplateId())
                .orElseThrow(() -> new ResourceNotFoundException("SpiritualTemplate", h.getTemplateId()));
        ScriptureReference scrip = scriptureRepository.findById(h.getScriptureId())
                .orElseThrow(() -> new ResourceNotFoundException("ScriptureReference", h.getScriptureId()));
        return new DetailResponse(
                h.getId(),
                h.getCategory().name(),
                h.getTitle(),
                h.getBody(),
                tpl.getSpiritualExplanation(),
                tpl.getSuggestedActionLabel(),
                tpl.getSuggestedActionRoute(),
                tpl.getTone(),
                h.getSentAt(),
                h.getOpenedAt(),
                h.isActionTaken(),
                new ScriptureDto(
                        scrip.getId(),
                        scrip.getRefCode(),
                        scrip.getBookName(),
                        scrip.getChapterNumber(),
                        scrip.getVerseNumber(),
                        scrip.getOriginalText(),
                        scrip.getTransliteration(),
                        scrip.getTranslation(),
                        scrip.getSourceUrl(),
                        scrip.getSpiritualTheme(),
                        scrip.getVerificationStatus()
                )
        );
    }

    @Transactional
    public void markOpened(UUID userId, UUID historyId) {
        SpiritualNotificationHistory h = requireOwnedHistory(userId, historyId);
        if (h.getOpenedAt() == null) {
            h.setOpenedAt(Instant.now());
            historyRepository.save(h);
        }
    }

    @Transactional
    public void markActionTaken(UUID userId, UUID historyId) {
        SpiritualNotificationHistory h = requireOwnedHistory(userId, historyId);
        h.setActionTaken(true);
        historyRepository.save(h);
    }

    /**
     * Evaluates candidate signals for one devotee and dispatches at most one
     * encouraging notification if eligible.
     */
    @Transactional
    public Optional<SpiritualNotificationHistory> evaluateAndDispatchForUser(UUID userId, Instant nowUtc) {
        SpiritualNotificationPreference pref = preferenceRepository.findByUserId(userId)
                .orElseGet(() -> defaultPref(userId));
        if (!pref.isEnabled()) return Optional.empty();

        ZoneId zone = ZoneId.of(pref.getTimezone());
        LocalDateTime nowLocal = LocalDateTime.ofInstant(nowUtc, zone);
        LocalDate todayLocal = nowLocal.toLocalDate();

        Instant dayStart = todayLocal.atStartOfDay(zone).toInstant();
        Instant dayEnd = todayLocal.plusDays(1).atStartOfDay(zone).toInstant();
        long sentToday = historyRepository.countByUserIdAndSentAtBetween(userId, dayStart, dayEnd);

        List<SadhanaEntry> recentEntries = sadhanaEntryRepository
                .findWithActivitiesByUserIdAndEntryDateBetweenOrderByEntryDateAsc(
                        userId, todayLocal.minusDays(14), todayLocal);
        SignalInput signals = deriveSignals(recentEntries, todayLocal);

        List<SpiritualNotificationTemplate> library = templateRepository
                .findByActiveTrueAndApprovalStatusAndLanguageCode("APPROVED", pref.getLanguageCode());
        List<SpiritualNotificationHistory> history = historyRepository
                .findByUserIdOrderBySentAtDesc(userId);

        Optional<SpiritualNotificationTemplate> chosenOpt = engine.selectNext(
                signals, pref, history, library, nowLocal, nowUtc, sentToday);
        if (chosenOpt.isEmpty()) return Optional.empty();

        SpiritualNotificationTemplate chosen = chosenOpt.get();
        SpiritualNotificationHistory record = new SpiritualNotificationHistory();
        record.setUserId(userId);
        record.setTemplateId(chosen.getId());
        record.setScriptureId(chosen.getScriptureId());
        record.setCategory(chosen.getCategory());
        record.setTitle(chosen.getTitle());
        record.setBody(chosen.getBody());
        record.setSentAt(nowUtc);
        record.setDeliveryStatus("DELIVERED");
        record = historyRepository.save(record);

        // Persist in existing inbox table so user can revisit after swiping OS push away
        notificationRepository.save(new Notification(
                userId, chosen.getTitle(), chosen.getBody(), "SPIRITUAL_ENCOURAGEMENT", false));

        List<String> fcmTokens = tokenRepository.findByUserId(userId).stream()
                .map(DeviceFcmToken::getToken)
                .toList();
        pushSender.send(
                userId,
                fcmTokens,
                chosen.getTitle(),
                chosen.getBody(),
                "/notifications/spiritual/" + record.getId(),
                record.getId()
        );
        return Optional.of(record);
    }

    private SignalInput deriveSignals(List<SadhanaEntry> recentEntries, LocalDate todayLocal) {
        int consecutiveMissed = 0;
        for (int i = 1; i <= 7; i++) {
            LocalDate d = todayLocal.minusDays(i);
            boolean filled = recentEntries.stream().anyMatch(e -> e.getEntryDate().equals(d));
            if (!filled) {
                consecutiveMissed++;
            } else {
                break;
            }
        }
        int lateCount = (int) recentEntries.stream()
                .filter(e -> !e.getEntryDate().isBefore(todayLocal.minusDays(7)))
                .filter(e -> e.getCardFillingMarks() <= 0)
                .count();
        boolean goodWeek = recentEntries.stream()
                .filter(e -> !e.getEntryDate().isBefore(todayLocal.minusDays(7)))
                .count() >= 6;

        return new SignalInput(
                consecutiveMissed,
                0,
                0,
                goodWeek,
                lateCount,
                false,
                LocalTime.of(22, 0),
                LocalTime.of(4, 30)
        );
    }

    private SpiritualNotificationHistory requireOwnedHistory(UUID userId, UUID historyId) {
        SpiritualNotificationHistory h = historyRepository.findById(historyId)
                .orElseThrow(() -> new ResourceNotFoundException("SpiritualNotification", historyId));
        if (!h.getUserId().equals(userId)) {
            throw new ForbiddenOperationException(
                    "FORBIDDEN", "You cannot access another user's notification.");
        }
        return h;
    }

    private SpiritualNotificationPreference defaultPref(UUID userId) {
        SpiritualNotificationPreference p = new SpiritualNotificationPreference();
        p.setUserId(userId);
        return p;
    }

    private PreferenceResponse toPrefResponse(SpiritualNotificationPreference p) {
        return new PreferenceResponse(
                p.isEnabled(),
                p.enabledCategorySet().stream().map(Enum::name).sorted().toList(),
                p.getDailyLimit(),
                p.isAutoAdaptFromActivity(),
                p.getQuietHoursStart(),
                p.getQuietHoursEnd(),
                p.getTimezone(),
                p.getLanguageCode()
        );
    }
}
