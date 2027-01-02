package com.sadhana.morningprogram;

import com.sadhana.morningprogram.dto.MpDtos.MpActivityEntryDto;
import com.sadhana.morningprogram.entity.MpAttendanceStatus;
import com.sadhana.morningprogram.service.MpNotificationEngine;
import com.sadhana.morningprogram.service.MpNotificationEngine.Category;
import org.junit.jupiter.api.Test;

import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;

class MpNotificationEngineTest {

    private final MpNotificationEngine engine = new MpNotificationEngine();

    private List<MpActivityEntryDto> entries(MpAttendanceStatus... statuses) {
        String[] codes = {"MANGAL_ARTI", "NARASIMHA_ARTI", "TULSI_ARTI", "SHIKSHA_ASHTAKAM", "MORNING_CLASS"};
        String[] names = {"Mangal Arati", "Narasimha Arati", "Tulsi Arati", "Shiksha Ashtakam", "Morning Class"};
        return List.of(
                new MpActivityEntryDto(UUID.randomUUID(), codes[0], names[0], statuses[0], null, null, null),
                new MpActivityEntryDto(UUID.randomUUID(), codes[1], names[1], statuses[1], null, null, null),
                new MpActivityEntryDto(UUID.randomUUID(), codes[2], names[2], statuses[2], null, null, null),
                new MpActivityEntryDto(UUID.randomUUID(), codes[3], names[3], statuses[3], null, null, null),
                new MpActivityEntryDto(UUID.randomUUID(), codes[4], names[4], statuses[4], null, null, null)
        );
    }

    @Test
    void classifiesAllSevenCategories() {
        assertEquals(Category.FULL_ATTENDANCE, engine.classify(entries(
                MpAttendanceStatus.PRESENT, MpAttendanceStatus.PRESENT, MpAttendanceStatus.PRESENT, MpAttendanceStatus.PRESENT, MpAttendanceStatus.PRESENT)));
        assertEquals(Category.ONE_ABSENT, engine.classify(entries(
                MpAttendanceStatus.PRESENT, MpAttendanceStatus.PRESENT, MpAttendanceStatus.PRESENT, MpAttendanceStatus.PRESENT, MpAttendanceStatus.ABSENT)));
        assertEquals(Category.TWO_OR_MORE_ABSENT, engine.classify(entries(
                MpAttendanceStatus.PRESENT, MpAttendanceStatus.ABSENT, MpAttendanceStatus.PRESENT, MpAttendanceStatus.PRESENT, MpAttendanceStatus.ABSENT)));
        assertEquals(Category.ONE_LATE, engine.classify(entries(
                MpAttendanceStatus.PRESENT, MpAttendanceStatus.LATE, MpAttendanceStatus.PRESENT, MpAttendanceStatus.PRESENT, MpAttendanceStatus.PRESENT)));
        assertEquals(Category.MIXED, engine.classify(entries(
                MpAttendanceStatus.PRESENT, MpAttendanceStatus.LATE, MpAttendanceStatus.PRESENT, MpAttendanceStatus.PRESENT, MpAttendanceStatus.ABSENT)));
        assertEquals(Category.ALL_LATE, engine.classify(entries(
                MpAttendanceStatus.LATE, MpAttendanceStatus.LATE, MpAttendanceStatus.LATE, MpAttendanceStatus.LATE, MpAttendanceStatus.LATE)));
        assertEquals(Category.ALL_ABSENT, engine.classify(entries(
                MpAttendanceStatus.ABSENT, MpAttendanceStatus.ABSENT, MpAttendanceStatus.ABSENT, MpAttendanceStatus.ABSENT, MpAttendanceStatus.ABSENT)));
    }

    @Test
    void rotatesTemplatesAndNeverNotifiesWhenUnmarked() {
        var full = entries(MpAttendanceStatus.PRESENT, MpAttendanceStatus.PRESENT,
                MpAttendanceStatus.PRESENT, MpAttendanceStatus.PRESENT, MpAttendanceStatus.PRESENT);
        var first = engine.buildForSubmission("Arjun Sharma", LocalDate.of(2026, 12, 31), full, null);
        var second = engine.buildForSubmission("Arjun Sharma", LocalDate.of(2027, 1, 1), full, first.templateIndex());
        assertNotNull(first);
        assertNotNull(second);
        assertNotEquals(first.templateIndex(), second.templateIndex());

        var unmarked = entries(MpAttendanceStatus.PRESENT, MpAttendanceStatus.UNMARKED,
                MpAttendanceStatus.PRESENT, MpAttendanceStatus.PRESENT, MpAttendanceStatus.PRESENT);
        assertNull(engine.buildForSubmission("Arjun", LocalDate.of(2027, 1, 2), unmarked, null));
    }

    @Test
    void generatesMilestonesFor7_15_30Only() {
        assertNotNull(engine.buildMilestoneMessage(7));
        assertNotNull(engine.buildMilestoneMessage(15));
        assertNotNull(engine.buildMilestoneMessage(30));
        assertNull(engine.buildMilestoneMessage(10));
    }
}
