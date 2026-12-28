# VOICE Sadhana Tracker — Mobile API Contract Changelog

| ID | Date | Area | Type | Contract impact | Flutter impact | Status |
|---|---|---|---|---|---|---|
| CHG-001 | 2026-12-28 | Seva | fix | BREAKING | NONE | Unreleased |
| Baseline | 2026-12-28 | All | chore | NONE | NONE | Released v0.5.0 |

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
