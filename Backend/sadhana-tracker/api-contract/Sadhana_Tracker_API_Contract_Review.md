# VOICE Sadhana Tracker API Contract Review (v0.2.0 Working Draft)

> **Important:** This contract is a **working draft (`0.2.0`)** and is **not production-ready**. All remaining `TODO` items (especially the Sadhana workbook scoring rules and Seva workbook catalogue/slots) and proposed endpoints (`x-proposed: true`) must be finalised and validated with an OpenAPI 3.0.3 validator before production implementation.

---

## 1. Decision Status Tracker (Updated with SRS v0.4 & Login Decisions)

| No. | Decision | Status | Impacted Endpoints / Schemas |
|---|---|---|---|
| 1 | Login method: Mobile OTP (no email/password) | **Confirmed** | `POST /auth/login`, `LoginRequest` |
| 2 | OTP expiry (`5` mins), resend cooldown (`45` sec), unlimited attempts, no lockout, no refresh token expiry | **Confirmed** (`verificationToken` lifecycle `TODO`) | `POST /auth/otp/request`, `POST /auth/otp/verify`, `POST /auth/refresh`, `OtpRequestData` |
| 3 | Preacher registration: preachers self-register; an existing authorised preacher approves before activation | **Confirmed** (Option A details `TODO` if extra fields exist) | `POST /registrations/preachers`, `/preacher/onboarding/*` |
| 4 | Sadhana workbook activities, categories (`BODY`, `SOUL`, `STUDIES_AND_CLEANLINESS`), data types (`BOOLEAN`, `INTEGER`, `DECIMAL`, `TIME`, `ENUM`), and group slabs extracted from workbook CSV | **Confirmed** (minor edge-case check on `Skill Learning` & Nakula/Bhima/Yudhishtir `To Bed` / `Study` slabs) | `GET /sadhana/activities`, `POST /sadhana/me/entries`, `PATCH /sadhana/me/entries/{id}`, `SadhanaActivityInput`, `SadhanaActivityDefinition` |
| 5 | Sadhana weekly closing (Sunday), correction deadline (**Monday 11:59 PM IST**), permanent locking (no admin/counsellor/devotee edits), and immutable correction audit history | **Confirmed** | `PATCH /sadhana/me/entries/{id}`, `SadhanaEntryData`, `SadhanaWeekData` |
| 6 | Counsellor-change workflow: only current assigned counsellor can approve/reject; destination-centre preacher not involved | **Confirmed** | `POST /counsellor-change-requests`, `/counsellor-change-requests/{id}/decision`, `CounsellorChangeRequestData` |
| 7 | Centre transfer workflow: requires two mandatory approvals (current counsellor + destination-centre designated preacher); new Member ID generated | **Confirmed** | `/centre-transfer-requests*`, `CentreTransferRequestData` |
| 8 | IM appointment authority & lifecycle: any authorised preacher can approve; devotee-only; outgoing IM must end first; no overlap | **Confirmed** | `/im/appointments*` |
| 9 | Exact Seva catalogue and slot structure | **TODO** — Retrieve Seva workbook | `GET /seva/catalogue`, `GET /seva/slots`, `SevaCatalogueItem`, `SevaSlot` |
| 10 | Seva request, allocation & verification statuses (`ALTERNATIVE_SEVA_ASSIGNED`, 7 completion verification statuses) | **Confirmed** | `/seva/requests*`, `/im/seva/*`, `SevaRequestData`, `SevaCompletionData` |
| 11 | Server timezone (**IST / `Asia/Kolkata`** confirmed); Seva notification boundary inclusivity & outside-window handling | **IST Confirmed** (Seva window boundaries `TODO`) | `POST /seva/assignments/{id}/completion`, `PATCH /sadhana/me/entries/{id}` |
| 12 | Leaderboard rules: 10 views, Option A monthly average of locked weekly scores (missing weeks & 0-week months excluded), Top 5 default (ties crossing rank 5 included), competition ranking (`1, 2, 2, 4`) with `uniqueId` display ordering | **Confirmed** (check: devotee full-ranking access vs. SRS 10.5 & decimal precision) | `/leaderboards/*` |
| 13 | Unique Member ID format (`GGD-00001`, `NYC-00001` — centre-prefixed permanent ID) | **Confirmed** | `UserProfile`, `DevoteeSummary`, `LeaderboardEntry` |
| 14 | `residenceStatus` (`ACTIVE_RESIDENT`, `NON_RESIDENT`, `TEMPORARILY_INACTIVE`) & `accountStatus` (`PENDING_APPROVAL`, `ACTIVE`, `REJECTED`, `SUSPENDED`, `DEACTIVATED`) | **Confirmed** | `DevoteeRegistrationRequest`, `UserProfile`, `RegistrationOptionsData` |
| 15 | Pre-login verification mechanism for registration status/resubmission & public vs. protected `/centres` and `/groups` | `TODO` | `GET /registrations/me/status`, `POST /registrations/me/resubmit`, `GET /centres`, `GET /groups` |

---

## 2. Missing Modules / Endpoints Identified from SRS v0.4 (To Add in Next Draft)

1. **Residence Status Change Workflow (SRS Section 8):**
   - `POST /residence-status-requests` (Devotee requests `ACTIVE_RESIDENT` / `NON_RESIDENT` / `TEMPORARILY_INACTIVE`)
   - `GET /residence-status-requests/me`
   - `POST /preacher/residence-status-requests/{id}/decision` (Only current assigned counsellor approves/rejects)
2. **Group Promotion Workflow (SRS Section 9.7):**
   - `POST /preacher/counselees/{id}/promote` (Counsellor promotes devotee between `Nakula`, `Arjuna`, `Bhima`, `Yudhishtir`, preserving historical scores)
3. **Leaderboard Metric Type (SRS Section 10):**
   - Add `metricType` query parameter (`PERCENTAGE` | `CONSISTENCY`) on `/leaderboards/*` endpoints.

---

## 3. Proposed Additional Endpoints (Pending Team Approval)

| Module | Method & Path | Purpose |
|---|---|---|
| Registration | `POST /registrations/preachers` | Preacher self-registration |
| Registration | `GET /registrations/{id}/history` | Registration submission and decision audit history |
| Counsellor | `GET /counsellor-change-requests/pending` | View pending counsellor change requests for current counsellor |
| Counsellor | `POST /counsellor-change-requests/{id}/decision` | Current counsellor approves/rejects counsellor change request |
| Sadhana | `GET /sadhana/me/entries/{id}/audit-history` | Audit history for corrected Sadhana entries |
| Seva | `GET /seva/requests/{id}/history` | Seva request workflow state history |
| Seva | `GET /seva/assignments/{id}/history` | Seva assignment, change, and completion history |
| Preacher | `GET /preacher/onboarding/pending` | View pending preacher registrations |
| Preacher | `POST /preacher/onboarding/{id}/decision` | Decide preacher registration |
| IM | `GET /im/appointments/current` | Look up current active IM appointment |
| IM | `GET /im/appointments/history` | View IM appointment history |
| IM | `POST /im/appointments` | Appoint a new IM (devotee only, no overlap) |
| IM | `POST /im/appointments/{id}/terminate` | Formally terminate outgoing IM appointment |
| Centre Transfer | `POST /centre-transfer-requests` | Submit centre transfer request |
| Centre Transfer | `GET /centre-transfer-requests/me` | View own centre transfer requests |
| Centre Transfer | `GET /centre-transfer-requests/pending` | View pending centre transfer requests |
| Centre Transfer | `POST /centre-transfer-requests/{id}/decision` | Current counsellor + destination preacher approvals |
| Centre Transfer | `GET /users/me/centre-history` | View own centre membership history |
