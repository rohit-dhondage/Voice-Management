# VOICE Sadhana Tracker — Mobile API Contract Changelog

| ID | Date | Area | Type | Contract impact | Flutter impact | Status |
|---|---|---|---|---|---|---|
| CHG-005 | 2026-12-30 | Comeback | feat | ADDITIVE | OPTIONAL | Unreleased |
| CHG-004 | 2026-12-30 | Notifications | feat | ADDITIVE | OPTIONAL | Unreleased |
| CHG-003 | 2026-12-29 | Sadhana Analytics | feat | ADDITIVE | OPTIONAL | Unreleased |
| CHG-002 | 2026-12-29 | Sadhana / Preacher | feat | ADDITIVE | OPTIONAL | Unreleased |
| CHG-001 | 2026-12-28 | Seva | fix | BREAKING | NONE | Unreleased |
| Baseline | 2026-12-28 | All | chore | NONE | NONE | Released v0.5.0 |

### CHG-005 - Add Comeback Mechanism API and additive journey/event tables   (2026-12-30)
- What changed: Added 4 additive endpoints under `/api/v1/comeback/**`, 2 new tables (`comeback_journeys`, `comeback_events`), server-side IST inactivity detection (default 3 full IST days, configurable via `app.comeback.inactivity-threshold-days`), optional 7-day journey (non-consecutive activity days), consecutive milestones (1/2/3/7 days, 0 points), and once-per-journey notification dispatch reusing existing `SpiritualNotificationPreference` + `SpiritualPushSender`.
- Why: Make returning to Sadhana after inactivity welcoming and effortless without modifying locked weeks, partial-save rules, scoring, streaks, or leaderboards.
- Endpoints / schemas / error codes: `GET /comeback/status`, `POST /comeback/welcome-shown`, `POST /comeback/welcome-dismissed`, `POST /comeback/start`. Errors: `401`, `500`.
- Contract impact: ADDITIVE (new endpoints and tables only).
- Flutter impact: OPTIONAL (add `WelcomeBackScreen` and `ComebackJourneyCard`).
- Database impact: 2 new additive tables (`comeback_journeys`, `comeback_events`). Existing tables untouched.
- Security / business rules touched: Per-user authorization only; locked weeks, partial-save rules, scores, streaks, and leaderboards strictly untouched.
- Tests added or changed: `ComebackServiceTest` (covering absences, new user exclusion, open/dismiss idempotency, Day 1-7 pause/resume, consecutive milestones, second comeback).
- Files changed: `project/api-contract/openapi.yaml`, `project/api-contract/CHANGELOG.md`, `com.sadhana.comeback/**`, `SadhanaServiceImpl.java`, `ComebackServiceTest.java`.

### CHG-004 - Add Krishna-conscious spiritual notification engine API   (2026-12-30)
- What changed: Added additive backend tables, deterministic anti-repetition engine, push sender abstraction (log-only default until FCM credentials are configured), opt-in hourly scheduler (`app.spiritual-notifications.scheduler-enabled=false` default), and 6 REST endpoints under `/api/v1/notifications/spiritual/**`.
- Why: Support compassionate, scripture-inspired devotional encouragement notifications without guilt, spam, or duplicate delivery.
- Endpoints / schemas / error codes: `GET/PUT /notifications/spiritual/preferences`, `GET /notifications/spiritual/history`, `GET /notifications/spiritual/{id}`, `POST /notifications/spiritual/{id}/opened`, `POST /notifications/spiritual/{id}/action-taken`. Errors: `400`, `401`, `403`, `404`, `500`.
- Contract impact: ADDITIVE (new endpoints and tables only; existing inbox endpoints untouched).
- Flutter impact: OPTIONAL (wire Dio repository to replace mock state in `SpiritualNotificationsController`).
- Database impact: 4 new additive tables (`scripture_references`, `spiritual_notification_templates`, `spiritual_notification_preferences`, `spiritual_notification_history`). Existing tables untouched.
- Security / business rules touched: Per-user authorization on all history/detail/preference endpoints; scheduler disabled by default; unapproved/unverified scripture never delivered in production; no Firebase secrets in repo.
- Tests added or changed: `SpiritualNotificationEngineTest` (unit tests for master toggle, disabled categories, adaptive quiet hours, daily limit, priority ordering, and anti-repetition rotation).
- Files changed: `project/api-contract/openapi.yaml`, `project/api-contract/CHANGELOG.md`, `com.sadhana.notification.spiritual/**`, `SpiritualNotificationEngineTest.java`.

### CHG-003 - Add ONE_WEEK, ONE_MONTH, THREE_MONTHS values to AnalyticsPeriod   (2026-12-29)
- What changed: Added `ONE_WEEK`, `ONE_MONTH`, and `THREE_MONTHS` enum values to `AnalyticsPeriod` and `openapi.yaml` (keeping existing values for backward compatibility).
- Why: Align analytics period selector with user-friendly `1W / 1M / 3M / 6M` filters.
- Endpoints / schemas / error codes: `GET /sadhana/me/analytics`, `GET /preacher/devotees/{devoteeId}/analytics`, `SadhanaAnalyticsData.period`.
- Contract impact: ADDITIVE (new optional enum values only).
- Flutter impact: OPTIONAL (UI switches chips to `1W / 1M / 3M / 6M`).
- Database impact: None.
- Security / business rules touched: None.
- Tests added or changed: Verified existing backend test suite (`15/15`).
- Files changed: `AnalyticsPeriod.java`, `project/api-contract/openapi.yaml`, `project/api-contract/CHANGELOG.md`.

### CHG-002 - Add devotee and preacher Sadhana analytical dashboard endpoints   (2026-12-29)
- What changed: Added `GET /api/v1/sadhana/me/analytics` for devotees and `GET /api/v1/preacher/devotees/{devoteeId}/analytics` for preachers/counsellors (reusing the exact same server-calculated response and `requireDevoteeInScope` authorization check). No database schema changes required.
- Why: Provide devotees with a detailed server-authoritative Sadhana analytical dashboard and allow preachers/counsellors to inspect the identical read-only analytics for their assigned counselees and centre residents.
- Endpoints / schemas / error codes: `GET /sadhana/me/analytics`, `GET /preacher/devotees/{devoteeId}/analytics`, `SadhanaAnalyticsApiResponse`, `SadhanaAnalyticsData`; errors `400`, `401`, `403 OUT_OF_SCOPE`, `404`, `500`.
- Contract impact: ADDITIVE (two new read-only GET endpoints and schemas; no existing endpoints changed).
- Flutter impact: OPTIONAL — replace `MockSadhanaAnalyticsRepository` with a `Dio` implementation calling `GET /sadhana/me/analytics` and add a button on the preacher devotee detail screen calling `GET /preacher/devotees/{devoteeId}/analytics`.
- Database impact: None (reads existing `sadhana_entries` and `sadhana_entry_activities` tables).
- Security / business rules touched: Preacher scope enforced (`isCounselee || isSameCentre`, `403 OUT_OF_SCOPE` otherwise); `STUDY_HOURS` automatically omitted for `YUDHISHTIR`; locked weeks only for finalized averages; late entries count toward consistency with `0` card-filling marks; privacy-safe own rank history only.
- Tests added or changed: `SadhanaAnalyticsServiceTest` (3/3 passed).
- Files changed: `project/api-contract/openapi.yaml`, `project/api-contract/CHANGELOG.md`, `SadhanaEntryRepository.java`, `AnalyticsPeriod.java`, `SadhanaAnalyticsResponse.java`, `SadhanaAnalyticsService.java`, `SadhanaAnalyticsServiceImpl.java`, `SadhanaController.java`, `PreacherV2Service.java`, `PreacherV2ServiceImpl.java`, `PreacherController.java`, `SadhanaAnalyticsServiceTest.java`.

### CHG-001 - Align Seva OpenAPI schemas with live Spring Boot DTOs   (2026-12-28)
- What changed: Updated 7 Seva schemas in `project/api-contract/openapi.yaml` (`SevaWeekStatusData`, `SevaAvailabilityItem`, `SevaBookingCreateRequest`, `SevaWeeklyProgressData`, `WeeklySevaRosterData`, `SevaReplacementRequestCreate`, `SevaReplacementRequestData`) to match the actual Spring Boot record fields deployed on Render. Kept `info.version` at `0.5.0`.
- Why: The live Spring Boot backend and `sadhna_tracker` already used these DTO field names; aligning the contract removes drift between code and spec.
- Endpoints / schemas / error codes: `SevaWeekStatusData`, `SevaAvailabilityItem`, `SevaBookingCreateRequest`, `SevaWeeklyProgressData`, `WeeklySevaRosterData`, `SevaReplacementRequestCreate`, `SevaReplacementRequestData`.
- Contract impact: BREAKING (field renames/replacements in Seva schemas to match deployed backend DTOs; approved by project owner before editing).
- Flutter impact: NONE (`sadhna_tracker` already handles all of these field names via commits `0953a52`, `ddee476`, and `f302485`).
- Database impact: None.
- Security / business rules touched: None.
- Tests added or changed: YAML syntax & `$ref` validation check run; backend `./mvnw test` could not run locally because JDK 21 is not on `PATH`.
- Files changed: `project/api-contract/openapi.yaml`, `project/api-contract/CHANGELOG.md`.

### Baseline - Contract v0.5.0 baseline   (2026-12-28)
- What changed: Established `project/api-contract/CHANGELOG.md` matching `openapi.yaml` v0.5.0 at backend commit `ff256a3`.
- Why: Part B4 of `AGENTS.md` requires a changelog index for tracking API contract changes.
- Endpoints / schemas / error codes: See `project/api-contract/openapi.yaml` (v0.5.0).
- Contract impact: NONE.
- Flutter impact: NONE.
- Database impact: None.
- Security / business rules touched: None.
- Tests added or changed: None.
- Files changed: `project/api-contract/CHANGELOG.md`.
