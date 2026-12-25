# Flutter Contract Answers & Finalized Decisions (v0.4.0)

All 8 questions from the Flutter side are now **confirmed**, **applied to `openapi.yaml` and the backend**, and **pushed to `main`**.

---

## 1. Prasadam Area Cleaning — Default Daily Capacity
- **Confirmed:** **`2`** per day.
- **Backend:** Already seeded with `capacityPerDay = 2` in `DataSeeder.java`.

## 2. Skill Learning — Weekly Target Minutes
- **Confirmed:** **`600` minutes/week** (10 hours/week) for all 4 groups (`Nakula`, `Arjuna`, `Bhima`, `Yudhishtir`) for `10` max marks (`min(weeklyTotal / 600, 1) * 10`).
- **Backend:** Applied in `SadhanaScoringSpec.java` and `WorkbookSadhanaScoringEngine.java`.

## 3. Yudhishtir Study Hours & Category Max
- **Confirmed:** `Yudhishtir` has **no `STUDY_HOURS` item**, and its `Studies & Cleanliness` weekly max is **`115`** (`Cleanliness 35 + Cleaning Allotted Area 35 + Skill Learning 10 + Filling Sadhana Card 35`).
- `Nakula`, `Arjuna`, and `Bhima` have `Studies & Cleanliness` max **`170`** with `STUDY_HOURS` weekly targets of **`13`**, **`30`**, and **`30` hours** respectively.

## 4. Mid-Week Group Promotion Scoring
- **Confirmed:** When a devotee is promoted mid-week, **weekly-total targets** (`SP_BOOK_READING_MINUTES`, `PRESCRIBED_HEARING_MINUTES`, `STUDY_HOURS`, `SKILL_LEARNING`) use the **start-of-week group** for that week, while **daily slabs** (`Wake Up`, `To Bed`, etc.) use the **devotee's group on each entry date**.

## 5. Seva Rejected After Week End & Late Reports
- **Confirmed:**
  - **Late reports awaiting verification** (`LATE_AWAITING_VERIFICATION`) **count as done** toward the weekly Seva minimum.
  - If an IM later **rejects** a reported Seva (`REJECTED` / `LATE_REJECTED`) after the week ends, the **weekly count recalculates automatically** (excluding the rejected Seva) and the **devotee is notified**.

## 6. First Preacher Role & New Centres
- **Confirmed:** The **first-preacher approval role can be transferred**, and the **developer creates new centre records**.

## 7. `GET /api/v1/leaderboards/me` — `metricType` Parameter
- **Confirmed:** `GET /api/v1/leaderboards/me` now accepts an optional `metricType` query parameter (`PERCENTAGE` default | `CONSISTENCY`), so the "My Rank" summary matches the selected leaderboard toggle.

## 8. `GET /api/v1/sadhana/me/stats` (Streaks) & Seva v2 Endpoints
- **Confirmed & Approved:** `x-proposed: true` has been removed from `/sadhana/me/stats`, `/sadhana/me/entries/{id}/audit-history`, and all finalized Seva v2 / On Break endpoints in `openapi.yaml`. All streak tiles and Seva v2 booking/replacement features can be enabled in Flutter.
