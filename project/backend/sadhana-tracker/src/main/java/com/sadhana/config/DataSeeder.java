package com.sadhana.config;

import com.sadhana.centre.entity.Centre;
import com.sadhana.centre.repository.CentreRepository;
import com.sadhana.group.entity.SadhanaGroup;
import com.sadhana.group.repository.SadhanaGroupRepository;
import com.sadhana.sadhana.entity.ActivityUnit;
import com.sadhana.sadhana.entity.ActivityValueType;
import com.sadhana.sadhana.entity.SadhanaActivity;
import com.sadhana.sadhana.entity.SadhanaCategory;
import com.sadhana.sadhana.repository.SadhanaActivityRepository;
import com.sadhana.seva.entity.OfferingWindowType;
import com.sadhana.seva.entity.SevaCatalogueItem;
import com.sadhana.seva.entity.SevaSlot;
import com.sadhana.seva.repository.SevaCatalogueRepository;
import com.sadhana.seva.repository.SevaSlotRepository;
import lombok.extern.slf4j.Slf4j;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

/**
 * Idempotent startup seeder for initial VOICE centres, Sadhana groups,
 * Sadhana Card workbook activities, and starter Seva catalogue/slots.
 */
@Slf4j
@Component
public class DataSeeder implements ApplicationRunner {

    private final CentreRepository centreRepository;
    private final SadhanaGroupRepository sadhanaGroupRepository;
    private final SadhanaActivityRepository sadhanaActivityRepository;
    private final SevaCatalogueRepository sevaCatalogueRepository;
    private final SevaSlotRepository sevaSlotRepository;

    public DataSeeder(
            CentreRepository centreRepository,
            SadhanaGroupRepository sadhanaGroupRepository,
            SadhanaActivityRepository sadhanaActivityRepository,
            SevaCatalogueRepository sevaCatalogueRepository,
            SevaSlotRepository sevaSlotRepository
    ) {
        this.centreRepository = centreRepository;
        this.sadhanaGroupRepository = sadhanaGroupRepository;
        this.sadhanaActivityRepository = sadhanaActivityRepository;
        this.sevaCatalogueRepository = sevaCatalogueRepository;
        this.sevaSlotRepository = sevaSlotRepository;
    }

    @Override
    @Transactional
    public void run(ApplicationArguments args) {
        seedCentresIfEmpty();
        seedGroupsIfEmpty();
        seedSadhanaActivitiesIfEmpty();
        seedSevaDefaultsIfEmpty();
    }

    private void seedCentresIfEmpty() {
        if (centreRepository.count() > 0) {
            return;
        }
        List<Centre> defaults = List.of(
                new Centre("GGD", "GGD VOICE", "Pune"),
                new Centre("NYC", "Narhe Youth Center", "Pune")
        );
        centreRepository.saveAll(defaults);
        log.info("Seeded {} default VOICE centres", defaults.size());
    }

    private void seedGroupsIfEmpty() {
        if (sadhanaGroupRepository.count() > 0) {
            return;
        }
        List<SadhanaGroup> defaults = List.of(
                new SadhanaGroup("NAKULA", "Nakula", 1, 3),
                new SadhanaGroup("ARJUNA", "Arjuna", 2, 4),
                new SadhanaGroup("BHIMA", "Bhima", 3, 4),
                new SadhanaGroup("YUDHISHTIR", "Yudhishtir", 4, 4)
        );
        sadhanaGroupRepository.saveAll(defaults);
        log.info("Seeded {} default Sadhana groups", defaults.size());
    }

    private void seedSadhanaActivitiesIfEmpty() {
        if (sadhanaActivityRepository.count() > 0) {
            return;
        }
        List<SadhanaActivity> activities = List.of(
                new SadhanaActivity("WAKE_UP_TIME", "Wake Up Time", SadhanaCategory.BODY,
                        ActivityValueType.TIME, ActivityUnit.HH_MM, null, null, null, 1),
                new SadhanaActivity("DAY_REST_MINUTES", "Day Rest (mins)", SadhanaCategory.BODY,
                        ActivityValueType.INTEGER, ActivityUnit.MINUTES, null, 0.0, 600.0, 2),
                new SadhanaActivity("TO_BED_TIME", "To Bed Time", SadhanaCategory.BODY,
                        ActivityValueType.TIME, ActivityUnit.HH_MM, null, null, null, 3),

                new SadhanaActivity("JAPA_COMPLETION_TIME", "Japa Completion Time", SadhanaCategory.SOUL,
                        ActivityValueType.TIME, ActivityUnit.HH_MM, null, null, null, 4),
                new SadhanaActivity("SP_BOOK_READING_MINUTES", "SP Book Reading (mins)", SadhanaCategory.SOUL,
                        ActivityValueType.INTEGER, ActivityUnit.MINUTES, null, 0.0, 600.0, 5),
                new SadhanaActivity("PRESCRIBED_HEARING_MINUTES", "Prescribed Lecture Hearing (mins)", SadhanaCategory.SOUL,
                        ActivityValueType.INTEGER, ActivityUnit.MINUTES, null, 0.0, 600.0, 6),
                new SadhanaActivity("COMMON_COUNSELLOR_CLASS", "Common Hearing / Counsellor Class", SadhanaCategory.SOUL,
                        ActivityValueType.BOOLEAN, ActivityUnit.BOOLEAN, null, null, null, 7),
                new SadhanaActivity("MANGAL_ARTI_NA_TA", "Mangal Arti + NA + TA", SadhanaCategory.SOUL,
                        ActivityValueType.ENUM, ActivityUnit.STATUS, "ON_TIME,LATE,ABSENT", null, null, 8),
                new SadhanaActivity("MORNING_CLASS", "Morning Class", SadhanaCategory.SOUL,
                        ActivityValueType.ENUM, ActivityUnit.STATUS, "ON_TIME,LATE,ABSENT", null, null, 9),
                new SadhanaActivity("SHIKSHASHTAKAM_REPORTING", "Shikshashtakam Reporting", SadhanaCategory.SOUL,
                        ActivityValueType.ENUM, ActivityUnit.STATUS, "ON_TIME,LATE,ABSENT", null, null, 10),

                new SadhanaActivity("STUDY_HOURS", "Personal Study / Working Hours", SadhanaCategory.STUDIES_AND_CLEANLINESS,
                        ActivityValueType.DECIMAL, ActivityUnit.HOURS, null, 0.0, 24.0, 11),
                new SadhanaActivity("COLLEGE_CLASS_BUNKS", "College Classes Bunked", SadhanaCategory.STUDIES_AND_CLEANLINESS,
                        ActivityValueType.INTEGER, ActivityUnit.COUNT, null, 0.0, 20.0, 12),
                new SadhanaActivity("COLLEGE_CLASS_SLEEPS", "Sleeps in College Class", SadhanaCategory.STUDIES_AND_CLEANLINESS,
                        ActivityValueType.INTEGER, ActivityUnit.COUNT, null, 0.0, 20.0, 13),
                new SadhanaActivity("CLEANLINESS", "Cleanliness (Fresh Dhoti Kurta / Bathing)", SadhanaCategory.STUDIES_AND_CLEANLINESS,
                        ActivityValueType.BOOLEAN, ActivityUnit.BOOLEAN, null, null, null, 14),
                new SadhanaActivity("CLEANING_ALLOTTED_AREA", "Cleaning Allotted Area", SadhanaCategory.STUDIES_AND_CLEANLINESS,
                        ActivityValueType.BOOLEAN, ActivityUnit.BOOLEAN, null, null, null, 15),
                new SadhanaActivity("SKILL_LEARNING", "Skill Learning", SadhanaCategory.STUDIES_AND_CLEANLINESS,
                        ActivityValueType.BOOLEAN, ActivityUnit.BOOLEAN, null, null, null, 16)
        );
        sadhanaActivityRepository.saveAll(activities);
        log.info("Seeded {} Sadhana workbook activities", activities.size());
    }

    private void seedSevaDefaultsIfEmpty() {
        if (sevaCatalogueRepository.count() > 0 || sevaSlotRepository.count() > 0) {
            return;
        }
        List<Centre> centres = centreRepository.findAll();
        for (Centre centre : centres) {
            sevaCatalogueRepository.saveAll(List.of(
                    new SevaCatalogueItem(centre.getId(), "Prasadam Hall Area", "Area cleaning", OfferingWindowType.NONE),
                    new SevaCatalogueItem(centre.getId(), "Corridor Area", "Area cleaning (max 2/week)", OfferingWindowType.NONE),
                    new SevaCatalogueItem(centre.getId(), "Temple Hall", "Area cleaning", OfferingWindowType.NONE),
                    new SevaCatalogueItem(centre.getId(), "Outside Area", "Area cleaning (max 2/week, all groups)", OfferingWindowType.NONE),
                    new SevaCatalogueItem(centre.getId(), "Basin Cleaning", "Cleaning (all groups)", OfferingWindowType.NONE),
                    new SevaCatalogueItem(centre.getId(), "Vegetables Purchasing", "Purchasing (max 1/week)", OfferingWindowType.NONE),
                    new SevaCatalogueItem(centre.getId(), "Morning Offering", "Morning Offering (05:00-10:00 IST)", OfferingWindowType.MORNING_OFFERING),
                    new SevaCatalogueItem(centre.getId(), "Noon Offering", "Noon Offering (11:00-15:00 IST)", OfferingWindowType.NOON_OFFERING),
                    new SevaCatalogueItem(centre.getId(), "Evening Offering", "Evening Offering (17:00-21:00 IST)", OfferingWindowType.EVENING_OFFERING)
            ));
            sevaSlotRepository.saveAll(List.of(
                    new SevaSlot(centre.getId(), "Morning", "05:00", "10:00", 2),
                    new SevaSlot(centre.getId(), "Noon", "11:00", "15:00", 2),
                    new SevaSlot(centre.getId(), "Evening", "17:00", "21:00", 1)
            ));
        }
        log.info("Seeded default Seva catalogue items and slots for {} centres", centres.size());
    }
}
