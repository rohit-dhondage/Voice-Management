package com.sadhana.morningprogram;

import com.sadhana.morningprogram.dto.MpDtos.MpActivityEntryDto;
import com.sadhana.morningprogram.dto.MpDtos.MpDayHistoryRecordDto;
import com.sadhana.morningprogram.entity.MpActivity;
import com.sadhana.morningprogram.entity.MpAttendanceStatus;
import com.sadhana.morningprogram.service.MorningProgramService;
import com.sadhana.sadhana.entity.SadhanaEntry;
import com.sadhana.sadhana.entity.SadhanaEntryActivity;
import org.junit.jupiter.api.Test;

import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;

class MpMismatchFlagsTest {

    private MpActivity activity(String code, String name, String crossCheck) {
        MpActivity a = new MpActivity();
        a.setId(UUID.randomUUID());
        a.setCode(code);
        a.setName(name);
        a.setSadhanaCrossCheckCode(crossCheck);
        return a;
    }

    private SadhanaEntry sadhanaEntry(LocalDate date, String code, String rawValue) {
        SadhanaEntry se = new SadhanaEntry();
        se.setEntryDate(date);
        SadhanaEntryActivity sa = new SadhanaEntryActivity();
        sa.setActivityCode(code);
        sa.setRawValue(rawValue);
        se.replaceActivities(List.of(sa));
        return se;
    }

    @Test
    void flagsWhenDevoteeLogsOnTimeAndMpMarksAbsentOrLate() {
        LocalDate d1 = LocalDate.of(2026, 12, 31);
        var acts = List.of(
                activity("MANGAL_ARTI", "Mangal Arati", "MANGAL_ARTI_NA_TA"),
                activity("MORNING_CLASS", "Morning Class", "MORNING_CLASS")
        );
        var days = List.of(new MpDayHistoryRecordDto(
                d1,
                false,
                List.of(
                        new MpActivityEntryDto(UUID.randomUUID(), "MANGAL_ARTI", "Mangal Arati", MpAttendanceStatus.ABSENT, null, null, null),
                        new MpActivityEntryDto(UUID.randomUUID(), "MORNING_CLASS", "Morning Class", MpAttendanceStatus.LATE, null, null, null)
                )
        ));
        var sadhana = List.of(
                sadhanaEntry(d1, "MANGAL_ARTI_NA_TA", "ON_TIME"),
                sadhanaEntry(d1, "MORNING_CLASS", "ON_TIME")
        );

        // Merge both activities into one SadhanaEntry for the same date
        SadhanaEntry combined = new SadhanaEntry();
        combined.setEntryDate(d1);
        SadhanaEntryActivity a1 = new SadhanaEntryActivity();
        a1.setActivityCode("MANGAL_ARTI_NA_TA");
        a1.setRawValue("ON_TIME");
        SadhanaEntryActivity a2 = new SadhanaEntryActivity();
        a2.setActivityCode("MORNING_CLASS");
        a2.setRawValue("ON_TIME");
        combined.replaceActivities(List.of(a1, a2));

        var flags = MorningProgramService.computeMismatchFlags(days, acts, List.of(combined));
        assertEquals(2, flags.size());
        assertEquals("MANGAL_ARTI", flags.get(0).activityCode());
        assertEquals(MpAttendanceStatus.ABSENT, flags.get(0).mpStatus());
        assertEquals("MORNING_CLASS", flags.get(1).activityCode());
        assertEquals(MpAttendanceStatus.LATE, flags.get(1).mpStatus());
    }

    @Test
    void doesNotFlagWhenPresentOrOnBreakOrNotOnTime() {
        LocalDate d1 = LocalDate.of(2026, 12, 30);
        var acts = List.of(activity("MANGAL_ARTI", "Mangal Arati", "MANGAL_ARTI_NA_TA"));

        var presentDay = List.of(new MpDayHistoryRecordDto(
                d1, false,
                List.of(new MpActivityEntryDto(UUID.randomUUID(), "MANGAL_ARTI", "Mangal Arati", MpAttendanceStatus.PRESENT, null, null, null))
        ));
        assertTrue(MorningProgramService.computeMismatchFlags(
                presentDay, acts, List.of(sadhanaEntry(d1, "MANGAL_ARTI_NA_TA", "ON_TIME"))).isEmpty());

        var breakDay = List.of(new MpDayHistoryRecordDto(
                d1, true,
                List.of(new MpActivityEntryDto(UUID.randomUUID(), "MANGAL_ARTI", "Mangal Arati", MpAttendanceStatus.ON_BREAK, null, null, null))
        ));
        assertTrue(MorningProgramService.computeMismatchFlags(
                breakDay, acts, List.of(sadhanaEntry(d1, "MANGAL_ARTI_NA_TA", "ON_TIME"))).isEmpty());

        var absentDay = List.of(new MpDayHistoryRecordDto(
                d1, false,
                List.of(new MpActivityEntryDto(UUID.randomUUID(), "MANGAL_ARTI", "Mangal Arati", MpAttendanceStatus.ABSENT, null, null, null))
        ));
        assertTrue(MorningProgramService.computeMismatchFlags(
                absentDay, acts, List.of(sadhanaEntry(d1, "MANGAL_ARTI_NA_TA", "ABSENT"))).isEmpty());
    }
}
