# VOICE Sadhana Tracker & Seva Management — Consolidated Business Logic Reference

> **Purpose:** Permanent single-source-of-truth summary of every requirement, rule, workbook detail, and architectural decision discussed on **19 December 2026** across Login/OTP, SRS v0.4, Sadhana Workbook CSV, Finalised Sadhana/Leaderboard Rules, and Seva Module Summary.

---


## 1. Architecture & API Standards
- **Stack:** Java 21, Spring Boot 3.5.x, PostgreSQL, Spring Data JPA/Hibernate (`ddl-auto=update`), Spring Security (JWT Bearer), Firebase Cloud Messaging (FCM), Flutter + Riverpod frontend.
- **Package Structure (`com.sadhana`):** `config`, `common/{response,exception,util}`, `security`, `auth/{controller,service,repository,entity,dto}`, `user/{controller,service,repository,entity,dto}`, `centre`, `group`, `registration`, `counsellor` *(to add)*, `sadhana`, `leaderboard`, `seva`, `preacher`, `im`, `notification`.
- **API Conventions:** Base path `/api/v1`, `camelCase` JSON, `UUID` internal IDs, `YYYY-MM-DD` dates, ISO 8601 UTC timestamps, `page` (`0`) & `size` (`20`, max `100`).
- **Response Wrappers:**
  - Success: `{ "success": true, "message": "...", "data": ..., "meta": null | PaginationMeta }`
  - Errors: RFC 9457 `application/problem+json` (`type`, `title`, `status`, `detail`, `instance`, `code`, `errors[]`).
- **Server-Authoritative Rule:** Backend always derives `userId`, `role`, centre permissions, counsellor relationship, IM appointment, active/inactive status, and all Sadhana scores. Never trust client-submitted scores or privileges.

---

## 2. Authentication & OTP Policy (Confirmed)
- **Login Method:** **Mobile OTP** (no email/password login).
- **OTP Expiry:** **5 minutes** (`300` seconds).
- **Resend Cooldown:** **45 seconds**.
- **Attempts & Lockout:** **Unlimited** verification attempts; **no** OTP lockout policy.
- **Refresh Tokens:** **No time-based expiry**; valid until explicitly invalidated via `POST /auth/logout`.
- **Security:** OTPs are never returned in API responses; profile responses never expose password hashes, OTPs, or refresh tokens.

---

## 3. Centres, Member IDs & Transfers
- **Multi-Centre Isolation:** Each user belongs to one centre at a time. Each centre has its own devotees, preachers, Member ID sequence, Sadhana group configs, scoring configs, Seva catalogue/rules, IM appointment, and leaderboards.
- **Member ID (`uniqueId`):** Auto-generated, globally unique, permanent, never reused, centre-prefixed (e.g., `GGD-00001` for GGD VOICE, `NYC-00001` for Narhe Youth Center). Changing counsellors does **not** change Member ID.
- **Centre Transfer (2 Mandatory Approvals):**
  1. Devotee's current assigned counsellor.
  2. Designated preacher of the destination centre.
  - On completion: user moves to destination centre, a **new Member ID** is generated, old Member ID is permanently retained, all historical Sadhana/Seva records are preserved, and counsellor assignment remains unchanged unless separately modified.

---

## 4. Roles, Registration, Privacy & Profile
- **Account Statuses:** `PENDING_APPROVAL`, `ACTIVE`, `REJECTED`, `SUSPENDED`, `DEACTIVATED`.
- **Devotee Registration:** Required: `fullName`, verified `mobileNumber` (OTP), `centreId`, `groupId`, `counsellorId`, `residenceStatus`. Optional: `email`, `profilePhotoUrl`. Account stays inactive until approved.
- **Registration Approval:** Any authorised preacher of the selected centre can approve or reject. First successful decision resolves it and removes it from other pending queues (records approver, decision, timestamp). Rejected applicants can edit and resubmit without creating a new account.
- **Preacher Registration:** Self-registration; requires approval by an existing authorised preacher before activation. Single account & permanent Member ID (retains normal devotee privileges).
- **Preacher Monitoring Scope:** View-only access to Sadhana & Seva records of:
  1. Every assigned counselee (regardless of centre).
  2. Every active resident of the preacher's own authorised centre (regardless of counsellor).
  - Deduplication: if a devotee falls in both, they appear **only once** in the preacher's dashboard.
  - Preachers **cannot** edit devotees' Sadhana entries/scores, verify/reject Seva completions, or override IM Seva allocations.
- **Profile Privacy:** Private community platform. Devotees cannot view other devotees' complete profiles, mobile numbers, individual Sadhana scores/history, or personal Seva records (except limited leaderboard fields).

---

## 5. Counsellor & Residence Status Management
- **Counsellor Assignment & Change:** Devotee can pick any registered preacher (even from another centre). **Only the current assigned counsellor** can approve or reject a counsellor-change request (no other preacher can decide it; remains pending if unresponsive). Preserves assignment history; does not change centre or Member ID.
- **Residence Statuses:** `ACTIVE_RESIDENT`, `NON_RESIDENT`, `TEMPORARILY_INACTIVE`.
- **Residence Status Change:** Devotee requests; **only current assigned counsellor** approves/rejects. Records previous status, new status, requester, approver, effective date, approval timestamp.
- **Temporary Inactivity (`TEMPORARILY_INACTIVE`):** Pauses Seva requirements, excludes from Seva allocation, records no incomplete-Seva deficiency; Sadhana tracking and leaderboard eligibility continue normally.

---

## 6. Sadhana Tracking, Workbook & Permanent Locking
- **Four Groups:** `Nakula`, `Arjuna`, `Bhima`, `Yudhishtir` (configurable per centre).
- **Group Promotion:** Counsellors can promote devotees; effective immediately upon approval; historical scores under previous group are preserved and never recalculated; scoring configuration versions must be stored.
- **Weekly Cycle & Permanent Locking (IST / `Asia/Kolkata`):**
  - Week runs **Monday to Sunday**.
  - Entries close at end of **Sunday**.
  - Correction & review window remains open until **Tuesday `00:00:00` IST exclusive**.
  - **At Tuesday `00:00:00` IST exclusive**, weekly scores become **permanently locked**.
  - **No devotee, counsellor, or administrator** can edit a locked score or reopen a locked week. **No API endpoint or admin override** may exist to modify/reopen locked scores.
  - Every pre-lock correction retains immutable audit history: `originalEntry`, `correctedEntry`, `reason`, `modifiedBy`, `timestamp`.
- **Daily Card-Filling Marks & Late Entries:**
  - Same-day or following-day submission before day ends (including Sunday submitted on Monday): **5 marks**.
  - Late submission after deadline: **0 card-filling marks**, still accepted/saved permanently, counts toward **Sadhana consistency**, never recovers lost card-filling marks.
  - Edits preserve original submission timestamp and original card-filling marks.
- **Workbook Activities & Slabs (from CSV):**
  - **BODY (Weekly max 175 each):**
    - `Wake Up` (`TIME` `HH:mm`): Nakula (`<=05:00`→25, `<05:15`→20, `<05:25`→15, `<05:30`→0, `>05:40`→-5); Arjuna/Bhima/Yudhishtir (`<03:55`→25, `<04:00`→20, `<04:05`→15, `<04:10`→10, `<04:15`→5, `<04:20`→0, `>04:25`→-5).
    - `Day Rest` (`INTEGER` mins): `<30`→25, `<=60`→20, `<=70`→15, `<=80`→10, `<=90`→5, `<=100`→0, `>100`→-5.
    - `To Bed` (`TIME` `HH:mm`): Nakula & Working (`<21:45`→25, `<22:00`→20, `<22:10`→15, `<22:15`→10, `<22:20`→5, `<22:30`→0, `>22:30`→-5); Arjuna/Bhima (`<21:30`→25, `<21:45`→20, `<22:00`→15, `<22:15`→5, `<22:20`→0, `>22:30`→-5).
  - **SOUL:**
    - `Japa` (`TIME` `HH:mm`, weekly max 175): `<06:30`→25, `<10:00`→20, `<13:00`→15, `<15:00`→10, `<18:00`→5, `<21:00`→0, `<00:00`→-5.
    - `SP Book Reading` (`INTEGER` mins, weekly max 120): Nakula 210 mins/wk; Arjuna 270 mins/wk (4.5 hrs); Bhima 300 mins/wk (5 hrs); Yudhishtir 330 mins/wk (5.5 hrs).
    - `Prescribed Lecture Hearing` (`INTEGER` mins, weekly max 30): Nakula 90 mins/wk (HG RSP 30, HDG ACBVSP 30, Spiritual Master 30); Arjuna 180 mins/wk (3 hrs); Bhima 210 mins/wk (3.5 hrs); Yudhishtir 240 mins/wk (4 hrs).
    - `Common Hearing / Counsellor Class` (`BOOLEAN`, once/week, max 10).
    - `Mangal Arti + NA + TA` (`ENUM`, weekly max 35): `ON_TIME` (5), `LATE` (2), `ABSENT` (0).
    - `Morning Class` (`ENUM`, weekly max 35): `ON_TIME` (5), `LATE` (2), `ABSENT` (0).
    - `Shikshashtakam Reporting` (`ENUM`, weekly max 35): `ON_TIME` (5), `LATE` (0), `ABSENT` (-5).
  - **STUDIES & CLEANLINESS:**
    - `Study / Working Hours` (`DECIMAL` hrs, weekly max 55): Nakula `13` hrs/wk, Arjuna `30` hrs/wk, Bhima `30` hrs/wk; omitted for Yudhishtir (Studies & Cleanliness max `115` vs `170` for other groups). Kept separately visible from cleanliness.
    - `Cleanliness` (`BOOLEAN`, weekly max 35: Fresh Dhoti Kurta in MP, bathing if slept > 1 hr).
    - `Cleaning Allotted Area` (`BOOLEAN`, weekly max 35).
    - `Skill Learning` (`INTEGER` mins, weekly max 10, target `600` mins/week across all groups).
    - `Filling Sadhana Card` (auto-calculated by backend, weekly max 35).

---

## 7. Leaderboards (Confirmed Rules `BR-001`–`BR-020`)
- **10 Views:** 4 group-wise weekly + 4 group-wise monthly (`Nakula`, `Arjuna`, `Bhima`, `Yudhishtir`) + 1 combined weekly + 1 combined monthly.
- **Metrics (SRS 10):** Sadhana Percentage (`Actual / Max * 100`, normalised across groups for combined) and Sadhana Consistency (`Days filled / Eligible days * 100`, late submissions count).
- **Monthly Calculation (Option A):** `sum(Locked Weekly Final Scores in Calendar Month) / count(Eligible Locked Weeks)`. Missing weeks excluded (not 0); devotees with 0 locked weeks in a month receive no artificial 0; current incomplete week excluded. Mid-month group promotions apply start-of-week group for weekly-total targets and per-date group for daily slabs.
- **Display & Ranking:**
  - Fields: `rank`, `devoteeName`, `uniqueId`, `group`, `score`.
  - **Top 5 by default** (if a tie crosses rank 5, include all tied devotees sharing that rank).
  - **Competition Ranking (`1, 2, 2, 4, 5`):** Equal scores share the exact same rank; `uniqueId` may be used as stable secondary display order without changing rank.
  - **Automatic Updates:** Recalculated automatically when weekly scores permanently lock at Tuesday `00:00:00` IST exclusive.

---

## 8. Seva Management & IM Lifecycle (v2)
- **Weekly Cycle & Requirements:** Monday–Sunday roster (opens Saturday `00:00:00` IST). Configurable weekly minimums: `Nakula` = 3, `Arjuna` = 4, `Bhima` = 4, `Yudhishtir` = 4.
- **10 Default Sevas (v0.4.0):** `Altar Cleaning` (cap 1), `Morning Offering` (cap 1), `Noon Offering` (cap 1), `Evening Offering` (cap 1), `Deity Plate` (cap 1), `Temple Hall Morning` (cap 1), `Prasadam Area Cleaning` (cap 2), `Basin Cleaning` (cap 1), `Outside Area` (cap 1, centre-wide max 2/wk), `Vegetables Purchasing` (cap 1, centre-wide max 1/wk).
- **Direct Booking & Replacement (Seva v2):** Active residents book open slots FCFS (`POST /seva/bookings`) and can transfer assignments via devotee-to-devotee replacement. IM can release assignments (`RELEASED`), create custom Sevas, and edit future daily capacity (`PATCH /im/seva/catalogue/{id}`).
- **Completion & Verification:** Simple confirmation (no photo). Deadline: end of Sunday (`NOT_REPORTED` afterward; late reporting allowed). Merged statuses: `ASSIGNED`, `NOT_REPORTED`, `AWAITING_VERIFICATION`, `VERIFIED`, `REJECTED`, `LATE_AWAITING_VERIFICATION`, `LATE_VERIFIED`, `LATE_REJECTED`, `RELEASED`. Late reports awaiting verification count toward weekly minimum; if rejected after week end, weekly count recalculates and devotee is notified. IM rejection requires a **mandatory reason**.
- **Real-Time Offering Notifications:** `Morning Offering` (`5:00 AM–10:00 AM`), `Noon Offering` (`11:00 AM–3:00 PM`), `Evening Offering` (`5:00 PM–9:00 PM`) — sent immediately to all `ACTIVE_RESIDENT` users of the centre upon completion reporting (independent of IM verification).
- **IM Designation:** Devotee account only (**never** a preacher). Exempt from all Sevas. Any authorised preacher can approve an IM appointment. Outgoing IM appointment must formally end before a new IM takes over; no two active IMs per centre simultaneously.

---

## 9. Confirmed Additions (v0.3.0 & v0.4.0 — 22 Dec 2026)
- **Seva v2:** Direct booking (`POST /seva/bookings`), devotee-to-devotee replacement, custom Sevas, `On Break` toggle (blocked while holding unreplaced future Sevas; >= 4 break days pauses weekly minimum), single merged assignment/completion status (including `RELEASED`), reported Sevas count toward minimum, Saturday `00:00:00` IST week opening, Seva weeks keyed by Monday, 10 default Sevas (`Outside Area` 2/wk, `Vegetables Purchasing` 1/wk), and IM capacity editing for future dates (`PATCH /im/seva/catalogue/{id}`).
- **Sadhana Scoring Spec (v0.4.0):** Final weekly score = `(Body % + Soul % + Studies & Cleanliness %) / 3`. Partial entries disallowed (explicit `notDoneValue` required). Checkpoint slabs (`upToAndIncluding`). `COLLEGE_CLASS_BUNKS`/`SLEEPS` removed. `Skill Learning` in `MINUTES`. `Yudhishtir` has no `STUDY_HOURS` (max `115` vs `170`). Tuesday `00:00:00` IST exclusive lock (locked weeks reject both new entries and edits); late entries & pre-lock backfills count toward streaks; `GET /sadhana/me/stats`.
- **Preacher & IM Controls (v0.4.0):** First preacher of a new centre approved by developer, subsequent preachers by that centre's first preacher; preacher suspend/reactivate devotees; direct residence status update (`PUT /preacher/devotees/{id}/residence-status`); IM resignation (`POST /im/appointments/resign`); new IM keeps existing booked Sevas.
- **Leaderboards:** `PERCENTAGE` (default) & `CONSISTENCY` (`metricType`), 2-decimal rounding, rank on rounded value, devotees Top 5 + own rank, preachers full scope (`GET /preacher/devotees` deduplicated).
- **Auth, Config & Photos:** `GET /app/config`, `PUT /users/me/notification-settings` (daily 9 PM Sadhana reminder toggle), `Retry-After` on `429`, `15`-min single-use `verificationToken`, multi-device sessions, limited token for pending/rejected users (status/resubmit/logout/`GET /users/me`), and backend multipart photo upload (`POST /users/me/profile-photo`, max 5 MB JPEG/PNG/WebP).

---

## 10. Morning Program Attendance & MP Incharge (Unreleased)
- **Single Designation Rule:** A devotee may hold **at most one** active centre designation at a time (`IM`, `OC`, `MORNING_PROGRAM_INCHARGE`, or `KITCHEN_INCHARGE`). No multiple concurrent roles.
- **MP Incharge Appointment:**
  - `ACTIVE_RESIDENT` devotees only (same centre), appointed by any authorised preacher of that same centre.
  - One active `MAIN` MP Incharge and optionally one active `BACKUP` MP Incharge per centre. Appointment history is preserved permanently (like IM).
  - MP Incharge still performs normal Sevas (no exemption) and records their own attendance.
- **Temporary Handover:** Active MP Incharge may send a temporary handover request to any `ACTIVE_RESIDENT` devotee of the same centre who holds **no** active designation. Once accepted, the delegate can record attendance. Original MP Incharge can **Reclaim** (take back seva) at any time to immediately end the delegation and resume.
- **Configurable Activities:** Per-centre configurable list, seeded in order with `Shiksha Ashtakam` (`SHIKSHA_ASHTAKAM`), `Mangal Arati` (`MANGAL_ARTI`), `Narasimha Arati` (`NARASIMHA_ARTI`), `Tulsi Arati` (`TULSI_ARTI`), and `Morning Class` (`MORNING_CLASS`). Editable by authorised preachers of that centre and Developer/Admin; removal soft-deactivates to preserve history.
- **Attendance Rules:**
  - Completely separate from Sadhana scores/streaks.
  - Initial state for a new date is `UNMARKED`. Recorded per activity as `PRESENT`, `LATE`, or `ABSENT`.
  - Reason for `LATE`/`ABSENT` is **optional**. Presets: `Health issue`, `Gone to temple`, `Gone to work`, `Exam study`, `Other` + optional custom note.
  - Resident roster includes `ACTIVE` + `ACTIVE_RESIDENT` devotees only (excludes preachers, non-residents, pending, rejected, suspended, deactivated, transferred-out).
  - **Historical `On Break` snapshot:** Rows with `onBreak` active for that date are locked as `ON_BREAK`. If a devotee toggles `onBreak` after morning attendance was already marked, existing records are unchanged and break applies from the **next consecutive day**.
  - **Dates & Locking:** Future dates blocked. Same **Tuesday `00:00:00` IST exclusive** weekly lock as Sadhana (locked weeks permanently read-only). Editable by MP Incharge before lock (no audit log required).
- **Visibility & Silent Cross-Check:**
  - MP Incharge marks & views all residents of their centre.
  - Same-centre preachers (for residents) and outside-centre counsellors (for assigned counselees) have read-only access inside the devotee detail window.
  - **Silent mismatch flag** (preacher-only, no push notification): appears silently in the devotee's MP Attendance view when the devotee self-logged `ON_TIME` in Sadhana while MP Incharge marked `LATE` or `ABSENT`.
  - Devotees have a read-only **My Morning Program** self-view in Accounts (privacy rule preserved — never see others' data).
- **Devotional Notification System:**
  - **One combined notification** per attendance submission (no duplicate pushes on identical saves or post-submission edits).
  - Categories A–G: Full Attendance (4 templates), 1 Absent (3), 2+ Absent (3), 1 Late (2), Mixed Attendance (dynamic summary), All Late, All Absent. Smart rotation avoids repeating the exact same template.
  - Consistency milestones: 7, 15, and 30 consecutive full-attendance days (sent once per milestone).
  - Unmarked reminder notification for MP Incharge if residents remain unmarked.
  - Tone: warm, encouraging, devotional; never guilty, shaming, or judgmental. Only verified quotations from Srila Prabhupada's books.

