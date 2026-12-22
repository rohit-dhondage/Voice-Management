# VOICE Sadhana Tracker API Contract Review (v0.3.0)

> **Status:** `openapi.yaml` has been updated to **v0.3.0** with **Seva v2** (direct booking & devotee-to-devotee replacement) and **all 24 confirmed business decisions**.

---

## 1. Confirmed Decisions Summary

| Area | Finalised Rule |
|---|---|
| **Seva v2 Flow** | Old request/slot/IM-approval workflow removed. Direct first-come-first-served booking (`POST /seva/bookings`) + devotee-to-devotee replacement (`/seva/assignments/{id}/replacement-*`). |
| **Seva Card Status** | Single merged status on `SevaAssignmentData`: `ASSIGNED`, `NOT_REPORTED`, `AWAITING_VERIFICATION`, `VERIFIED`, `REJECTED`, `LATE_AWAITING_VERIFICATION`, `LATE_VERIFIED`, `LATE_REJECTED`, `RELEASED`. |
| **On Break vs. Temporarily Inactive** | Separate concepts. `On Break` (`PUT /users/me/break`) is self-service for Seva only (Sadhana & leaderboard continue). Blocked while holding future unreplaced Sevas; IM can release Sevas or end break. Break >= 4 days in a Mon–Sun week pauses weekly minimum. |
| **Seva Weekly Minimum & Opening** | Reported Sevas (`AWAITING_VERIFICATION`) count toward the weekly minimum. Next week opens Saturday `00:00:00` IST (returned in UTC by `GET /seva/weeks/{weekStartDate}/status`). Weeks crossing a month boundary belong to the month of their Monday. |
| **Sadhana Streaks & Lock** | Late entries count toward streaks and consistency; streak breaks only if a day stays empty after the next day ends; pre-lock backfill restores streak; locked weeks (Tuesday `00:00:00` IST exclusive) allow **no new entries and no edits**. `NON_RESIDENT` & `TEMPORARILY_INACTIVE` days count normally. |
| **Offering Windows** | Morning (`05:00–10:00`), Noon (`11:00–15:00`), Evening (`17:00–21:00`) IST — inclusive on both boundaries. Outside-window reports save without broadcasting. At most **1 alert per assignment** (no duplicate alert on resubmission). |
| **Leaderboards** | `PERCENTAGE` (default) & `CONSISTENCY` (`metricType`), 2 decimal places (`84.50`), ranked on rounded value. Raw scores are not shown. Devotees see Top 5 + own rank; preachers see full rankings (`full=true`). |
| **Auth, Pre-Login & Photos** | `429` includes `Retry-After` header. Pending/rejected users verify by OTP to receive a limited token (status, resubmit, logout). `verificationToken` lasts `15` min (single-use). Multiple active device sessions allowed. Profile photos uploaded via `POST /users/me/profile-photo` (JPEG/PNG/WebP, max `5` MB); no Firebase Storage. |
| **Preacher Drill-Downs** | `GET /preacher/devotees/{devoteeId}/sadhana` (week-by-week with totals & days) & `GET /preacher/devotees/{devoteeId}/seva`. `PreacherRequestData.requestType`: `COUNSELLOR_CHANGE`, `RESIDENCE_STATUS_CHANGE`, `CENTRE_TRANSFER`. Group promotion is direct (`POST /preacher/counselees/{id}/promote`). |

---

## 2. Validation Status
- Checked `project/api-contract/openapi.yaml`: `97` paths, `137` schemas, `807` `$ref`s, `0` missing references, `0` duplicate path keys, `0` duplicate schema keys.
- Run `npx @redocly/cli lint project/api-contract/openapi.yaml` (or Swagger Editor) in an environment with Node/CLI tooling for full OpenAPI 3.0.3 schema linting.
