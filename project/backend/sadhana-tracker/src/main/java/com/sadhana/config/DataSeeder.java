package com.sadhana.config;

import com.sadhana.centre.entity.Centre;
import com.sadhana.centre.repository.CentreRepository;
import com.sadhana.group.entity.SadhanaGroup;
import com.sadhana.group.repository.SadhanaGroupRepository;
import lombok.extern.slf4j.Slf4j;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

/**
 * Idempotent startup seeder for initial VOICE centres and the four Sadhana groups
 * when using Hibernate schema management (without Flyway).
 */
@Slf4j
@Component
public class DataSeeder implements ApplicationRunner {

    private final CentreRepository centreRepository;
    private final SadhanaGroupRepository sadhanaGroupRepository;

    public DataSeeder(
            CentreRepository centreRepository,
            SadhanaGroupRepository sadhanaGroupRepository
    ) {
        this.centreRepository = centreRepository;
        this.sadhanaGroupRepository = sadhanaGroupRepository;
    }

    @Override
    @Transactional
    public void run(ApplicationArguments args) {
        seedCentresIfEmpty();
        seedGroupsIfEmpty();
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
}
