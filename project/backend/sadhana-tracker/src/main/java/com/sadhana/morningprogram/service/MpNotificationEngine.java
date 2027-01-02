package com.sadhana.morningprogram.service;

import com.sadhana.morningprogram.dto.MpDtos.MpActivityEntryDto;
import com.sadhana.morningprogram.entity.MpAttendanceStatus;
import org.springframework.stereotype.Component;

import java.time.LocalDate;
import java.util.List;
import java.util.stream.Collectors;

/**
 * Generates warm, encouraging, non-judgmental devotional notifications for
 * Morning Program attendance (Categories A–G, smart rotation, duplicate/edit
 * suppression, unmarked safety, and 7/15/30-day milestones).
 */
@Component
public class MpNotificationEngine {

    public enum Category {
        FULL_ATTENDANCE,
        ONE_ABSENT,
        TWO_OR_MORE_ABSENT,
        ONE_LATE,
        MIXED,
        ALL_LATE,
        ALL_ABSENT
    }

    public record GeneratedNotification(
            Category category,
            int templateIndex,
            String title,
            String previewBody,
            String fullBody,
            String signature
    ) {
    }

    public Category classify(List<MpActivityEntryDto> entries) {
        int total = entries.size();
        long present = entries.stream().filter(e -> e.status() == MpAttendanceStatus.PRESENT).count();
        long late = entries.stream().filter(e -> e.status() == MpAttendanceStatus.LATE).count();
        long absent = entries.stream().filter(e -> e.status() == MpAttendanceStatus.ABSENT).count();

        if (present == total) return Category.FULL_ATTENDANCE;
        if (absent == total) return Category.ALL_ABSENT;
        if (late == total) return Category.ALL_LATE;
        if (absent == 1 && late == 0 && present == total - 1) return Category.ONE_ABSENT;
        if (late == 1 && absent == 0 && present == total - 1) return Category.ONE_LATE;
        if (absent >= 2 && late == 0) return Category.TWO_OR_MORE_ABSENT;
        return Category.MIXED;
    }

    public GeneratedNotification buildForSubmission(
            String devoteeName,
            LocalDate date,
            List<MpActivityEntryDto> entries,
            Integer previousTemplateIndex
    ) {
        if (entries == null || entries.isEmpty()) return null;
        boolean hasIncomplete = entries.stream().anyMatch(
                e -> e.status() == MpAttendanceStatus.UNMARKED || e.status() == MpAttendanceStatus.ON_BREAK);
        if (hasIncomplete) return null;

        String firstName = devoteeName == null || devoteeName.isBlank()
                ? "Devotee"
                : devoteeName.trim().split("\\s+")[0];

        Category category = classify(entries);
        String summaryLines = entries.stream()
                .map(this::formatLine)
                .collect(Collectors.joining("\n"));
        String signature = date + "|" + entries.stream()
                .map(e -> e.activityCode() + ":" + e.status().name())
                .collect(Collectors.joining(","));

        List<String> templates = templatesFor(category, firstName, entries, summaryLines);
        int nextIdx = previousTemplateIndex == null ? 0 : (previousTemplateIndex + 1) % templates.size();

        return new GeneratedNotification(
                category,
                nextIdx,
                titleFor(category),
                previewFor(category, entries),
                templates.get(nextIdx),
                signature
        );
    }

    public String buildMilestoneMessage(int consecutiveFullDays) {
        return switch (consecutiveFullDays) {
            case 7 -> "Jaya! Hari Bol! 🎉\n\nSeven consecutive days of complete Morning Program attendance!\n\n"
                    + "Your dedication to Krishna consciousness is inspiring.\n\nKeep nurturing this beautiful habit and progressing in bhakti!";
            case 15 -> "Hari Bol! 🌺\n\n15 days of consistent Morning Program attendance!\n\n"
                    + "Your regularity is helping you build a strong foundation in devotional life.\n\nKeep going!";
            case 30 -> "Jaya Śrīla Prabhupāda! 🙏\n\n30 days of complete Morning Program attendance!\n\n"
                    + "What a beautiful milestone!\n\nMay you continue strengthening your relationship with Krishna through hearing, chanting and remembering Him.";
            default -> null;
        };
    }

    private String formatLine(MpActivityEntryDto e) {
        return switch (e.status()) {
            case PRESENT -> "✓ " + e.activityName() + " – Present";
            case LATE -> "◷ " + e.activityName() + " – Late";
            case ABSENT -> "– " + e.activityName() + " – Not attended";
            case ON_BREAK -> "• " + e.activityName() + " – On Break";
            case UNMARKED -> "◦ " + e.activityName() + " – Unmarked";
        };
    }

    private String titleFor(Category category) {
        return switch (category) {
            case FULL_ATTENDANCE -> "Hari Bol! Full Morning Program 🌸";
            case ONE_ABSENT -> "Hari Bol! Morning Program Update";
            case TWO_OR_MORE_ABSENT -> "Hare Krishna! Morning Program Update";
            case ONE_LATE -> "Hari Bol! Thank you for joining";
            case MIXED -> "Hari Bol! Morning Program Summary";
            case ALL_LATE -> "Hari Bol! Complete Morning Program";
            case ALL_ABSENT -> "Hare Krishna! Hope you are well";
        };
    }

    private String previewFor(Category category, List<MpActivityEntryDto> entries) {
        long present = entries.stream().filter(e -> e.status() == MpAttendanceStatus.PRESENT).count();
        long late = entries.stream().filter(e -> e.status() == MpAttendanceStatus.LATE).count();
        long absent = entries.stream().filter(e -> e.status() == MpAttendanceStatus.ABSENT).count();
        return switch (category) {
            case FULL_ATTENDANCE -> "You attended all " + entries.size() + " activities today. Keep going!";
            case ONE_ABSENT -> "You attended " + present + " of " + entries.size() + " activities today.";
            case TWO_OR_MORE_ABSENT -> "Tomorrow is a fresh opportunity to begin with Krishna.";
            case ONE_LATE -> "You joined all " + entries.size() + " activities today. Appreciate your effort!";
            case MIXED -> present + " Present, " + late + " Late, " + absent + " Not attended — tap for details.";
            case ALL_LATE -> "You attended all " + entries.size() + " activities today. Appreciate your effort!";
            case ALL_ABSENT -> "We missed your association today. Hope to see you tomorrow!";
        };
    }

    private List<String> templatesFor(
            Category category,
            String firstName,
            List<MpActivityEntryDto> entries,
            String summaryLines
    ) {
        String missed = entries.stream()
                .filter(e -> e.status() == MpAttendanceStatus.ABSENT)
                .map(MpActivityEntryDto::activityName)
                .findFirst().orElse(entries.getFirst().activityName());
        String lateAct = entries.stream()
                .filter(e -> e.status() == MpAttendanceStatus.LATE)
                .map(MpActivityEntryDto::activityName)
                .findFirst().orElse(entries.getFirst().activityName());

        int count = entries.size();
        String countWord = switch (count) {
            case 1 -> "One";
            case 2 -> "Two";
            case 3 -> "Three";
            case 4 -> "Four";
            case 5 -> "Five";
            case 6 -> "Six";
            default -> String.valueOf(count);
        };
        String countLower = countWord.toLowerCase();

        return switch (category) {
            case FULL_ATTENDANCE -> List.of(
                    "Hari Bol " + firstName + "! 🌸\n\nWhat a wonderful start to your day! You attended the complete Morning Program today.\n\n"
                            + summaryLines + "\n\nKeep nurturing this beautiful habit of beginning your day with Krishna.",
                    "Jaya Śrīla Prabhupāda! 🙏\n\n" + countWord + " beautiful opportunities to associate with Krishna, and you made the most of them today!\n\n"
                            + "'Always think of Me, become My devotee, worship Me and offer your homage unto Me.'\n— Bhagavad-gita 18.65\n\nKeep progressing in Krishna consciousness!",
                    "Hari Bol! 🌺\n\nAnother beautiful morning in Krishna's service!\n\nYour consistency in attending the Morning Program is worth appreciating.\n\nKeep going, one morning at a time!",
                    "Radhe Radhe " + firstName + "! 💛\n\nKrishna conscious mornings create beautiful spiritual habits.\n\nSo happy to see you complete all " + countLower + " activities today!\n\nMay you continue progressing in bhakti."
            );
            case ONE_ABSENT -> List.of(
                    "Hari Bol " + firstName + "! 🙏\n\nYou attended most of today's Morning Program! That's wonderful.\n\nYou couldn't make it to " + missed + " today, but every new morning brings another opportunity to reconnect with Krishna.\n\nKeep going! 🌸",
                    "Hare Krishna!\n\nA beautiful morning of devotional activities!\n\nWe hope you get the opportunity to attend " + missed + " tomorrow as well.\n\nEvery step in bhakti matters.",
                    "Hari Bol! 🌺\n\nYou made time for Krishna today.\n\nKeep nurturing that connection and gradually strengthen your morning sadhana.\n\nConsistency is built one sincere effort at a time."
            );
            case TWO_OR_MORE_ABSENT -> List.of(
                    "Hare Krishna " + firstName + "! 🙏\n\nWe hope your day is going well.\n\nToday's Morning Program had a few activities you couldn't attend.\n\nDon't lose heart. Tomorrow is another opportunity to begin your morning with Krishna!\n\nLooking forward to seeing you.",
                    "Hari Bol! 🌸\n\nSpiritual progress is a journey, not a race.\n\nWhatever today's circumstances were, keep your determination strong and take another step towards Krishna tomorrow.",
                    "Hare Krishna!\n\nWe missed your association in some parts of today's Morning Program.\n\nHope to see you participate more tomorrow.\n\nYour association is valuable! 💛"
            );
            case ONE_LATE -> List.of(
                    "Hari Bol " + firstName + "! 🌼\n\nYou made it to " + lateAct + " today, even though a little late!\n\nWe appreciate your effort.\n\nLet's try to be there on time tomorrow and make the most of our association.",
                    "Hare Krishna!\n\nBetter late than never!\n\nWe're happy you could participate in " + lateAct + ".\n\nLet's gradually work towards beginning our sadhana on time. 🙏"
            );
            case MIXED -> List.of(
                    "Hari Bol " + firstName + "! 🌸\n\nThank you for participating in today's Morning Program!\n\nYour attendance today:\n\n"
                            + summaryLines + "\n\nWe appreciate your efforts.\n\nLet's continue strengthening our morning sadhana, one day at a time!\n\nTomorrow is another beautiful opportunity to serve Krishna. 🙏"
            );
            case ALL_LATE -> List.of(
                    "Hari Bol " + firstName + "! 🌸\n\nWe're happy you participated in today's complete Morning Program!\n\nYou attended all " + countLower + " activities, although a little later than scheduled.\n\nLet's gradually work towards being on time so you can make the most of every opportunity for hearing and chanting.\n\nKeep going!"
            );
            case ALL_ABSENT -> List.of(
                    "Hare Krishna " + firstName + "! 🙏\n\nWe hope everything is going well.\n\nWe missed your association in today's Morning Program.\n\nDon't be discouraged. Every new day brings another opportunity to reconnect with Krishna through hearing, chanting and devotional service.\n\nHope to see you tomorrow! 🌸"
            );
        };
    }
}
