# VOICE Sadhana Tracker API Contract Review (v0.4.0)

> **Status:** `openapi.yaml` has been updated to **v0.4.0** incorporating **Seva v2**, all **24 confirmed decisions**, the **22 Dec 2026 Update (Section 8)**, and the **Sadhana Scoring Specification**.

---

## 1. What Was Added / Finalised in v0.4.0

| Area | Finalised Rule / Addition |
|---|---|
| **App Config & Reminders** | Added `GET /app/config` (`serverTimeUtc`, `minimumAppVersion`, `maintenanceMode`) and `PUT /users/me/notification-settings` (`dailySadhanaReminderEnabled`, default `true`). |
| **User Profile (`allOf` + Flags)** | `UserProfile` uses `role: [DEVOTEE, PREACHER]` + `isIm: boolean` + `onBreak: boolean` + `dailySadhanaReminderEnabled: boolean`, with `allOf` nullable wrappers on `group` and `counsellor` for Dart codegen. `GET /users/me` is also readable (read-only) with a limited-scope token (`PENDING_APPROVAL` / `REJECTED`) to inspect `accountStatus` and pre-fill resubmission forms. |
| **Sadhana Scoring Spec** | Weekly score = `(Body % + Soul % + Studies & Cleanliness %) / 3`. Removed `COLLEGE_CLASS_BUNKS` & `COLLEGE_CLASS_SLEEPS`. `Skill Learning` uses `MINUTES` (`600` mins/week target for all groups). `Yudhishtir` has no `STUDY_HOURS` item (max `115` vs `170`; Nakula/Arjuna/Bhima study targets `13`/`30`/`30` hrs). `SadhanaActivityDefinition` returns per-group `slabs`, `weeklyTarget`, `weeklyMaxMarks`, `notDoneValue`, `configVersion`. Partial daily entries are disallowed. `GET /sadhana/me/stats` (streaks) and `GET /sadhana/me/entries/{id}/audit-history` are finalised. |
| **Leaderboards** | Added `metricType` (`PERCENTAGE` default \| `CONSISTENCY`) to all 4 leaderboard endpoints and `GET /leaderboards/me`. |
| **Preacher Controls** | Added `GET /preacher/devotees` (deduplicated with `relationship`), `groupId`/`search` filters on `/counselees` & `/centre-residents`, `POST /preacher/devotees/{id}/suspend` & `/reactivate`, and `PUT /preacher/devotees/{id}/residence-status` (releasing future Sevas when `NON_RESIDENT`). |
| **IM Lifecycle & Capacity** | Added `PATCH /im/seva/catalogue/{id}` (edit capacity for future dates, >= assigned count) and `POST /im/appointments/resign`. New IM keeps already-booked Sevas and cannot book new ones. |
| **Seva Defaults (10 Sevas)** | `Altar Cleaning`, `Morning Offering`, `Noon Offering`, `Evening Offering`, `Deity Plate`, `Temple Hall Morning`, `Prasadam Area Cleaning`, `Basin Cleaning`, `Outside Area`, `Vegetables Purchasing`. Centre-wide limits: `Outside Area` (2/wk), `Vegetables Purchasing` (1/wk). |

---

## 2. Minor Open Items to Confirm (from 22 Dec Doc §4 & §8.5)
1. **Prasadam Area Cleaning** default daily capacity (`1` or `2`).
2. **Mid-week group promotion:** confirm scoring the whole week with the start-of-week group for weekly-total targets while daily slabs use the group on each date.
3. **Reported-but-rejected Seva at week end (§4):** confirm recalculating weekly count and notifying the devotee if IM later rejects; confirm late reports awaiting verification count as done.
4. **First preacher role:** confirm if the first-preacher approval role can be transferred and whether developer creates new centre records.

---

## 3. Validation Status
- Verified `project/api-contract/openapi.yaml`: `105` paths, `149` schemas, `871` `$ref`s, `0` missing references, `0` duplicate path keys, `0` duplicate schema keys.
