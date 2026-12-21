package com.sadhana.sadhana.service;

import com.sadhana.common.util.IstTimeUtil;
import com.sadhana.sadhana.entity.SadhanaEntry;
import com.sadhana.sadhana.repository.SadhanaEntryRepository;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;

/**
 * Automatically locks Sadhana weeks whose Monday 11:59 PM IST correction deadline has passed.
 * Once locked, scores are permanently immutable.
 */
@Slf4j
@Component
public class SadhanaWeeklyLockScheduler {

    private final SadhanaEntryRepository entryRepository;

    public SadhanaWeeklyLockScheduler(SadhanaEntryRepository entryRepository) {
        this.entryRepository = entryRepository;
    }

    @Scheduled(cron = "0 0 0 * * TUE", zone = "Asia/Kolkata")
    @Transactional
    public void lockCompletedWeeks() {
        Instant now = Instant.now();
        LocalDate currentWeekStart = IstTimeUtil.weekStartMonday(IstTimeUtil.todayIst());
        LocalDate completedWeekCutoff = currentWeekStart.minusWeeks(1);

        List<SadhanaEntry> unlocked = entryRepository
                .findByLockedFalseAndWeekStartDateLessThanEqual(completedWeekCutoff);

        if (unlocked.isEmpty()) {
            return;
        }

        int lockedCount = 0;
        for (SadhanaEntry entry : unlocked) {
            if (IstTimeUtil.isWeekLocked(entry.getEntryDate(), now)) {
                entry.setLocked(true);
                entry.setLockedAt(IstTimeUtil.weeklyLockDeadlineUtc(entry.getWeekStartDate()));
                lockedCount++;
            }
        }
        entryRepository.saveAll(unlocked);
        log.info("Permanently locked {} Sadhana entries past Monday 11:59 PM IST deadline", lockedCount);
    }
}
